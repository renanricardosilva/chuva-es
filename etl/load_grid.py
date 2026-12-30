"""Carga da chuva em grade no contrato do PostgreSQL, a partir dos arquivos públicos (ADR 0010, #150).

Baixa os três arquivos, confere e troca o conteúdo das tabelas numa transação só: se algo falhar, as tabelas
ficam como estavam. Pode ser rodada quantas vezes for preciso.
"""
import argparse
import shutil
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

from sqlalchemy import text

from etl.db import get_engine
from etl.grade_publicada import BASE_URL, TABLES, check, read_table
from etl.manifesto import register_load

RAW = Path('data/raw/grade')
CREATE = Path('sql/08_grade.sql')
SOURCE = 'CPTEC/INPE'

INSERT_SOURCE = text("""
    INSERT INTO dim_fonte (sigla, nome, url)
    VALUES (:sigla, 'Centro de Previsão de Tempo e Estudos Climáticos (INPE)', 'https://www.cptec.inpe.br')
    ON CONFLICT (sigla) DO NOTHING;
""")


def download(folder, attempts=4):
    """Baixa os arquivos publicados. Insiste se o GitHub estiver no meio da troca diária de um deles."""
    folder.mkdir(parents=True, exist_ok=True)
    for spec in TABLES.values():
        target = folder / spec['arquivo']
        partial = target.with_suffix('.parcial')
        for attempt in range(1, attempts + 1):
            try:
                with urllib.request.urlopen(f"{BASE_URL}/{spec['arquivo']}", timeout=60) as answer, \
                        open(partial, 'wb') as file:
                    shutil.copyfileobj(answer, file)
                break
            except (urllib.error.URLError, TimeoutError):
                if attempt == attempts:
                    raise
                time.sleep(10 * attempt)
        partial.replace(target)


def count_changes(conn, name, spec):
    """Quantas linhas são novas e quantas mudaram, contra o que já está na tabela."""
    same_key = ' AND '.join(f'n.{column} = a.{column}' for column in spec['chave'])
    value = spec['valor']
    return conn.execute(text(f"""
        SELECT count(*) FILTER (WHERE a.{value} IS NULL),
               count(*) FILTER (WHERE abs(n.{value} - a.{value}) > 0.0011)
        FROM nova AS n LEFT JOIN marts.{name} AS a ON {same_key};
    """)).one()


def replace_table(conn, name, frame):
    """Copia as linhas para uma tabela temporária, conta o que mudou e troca o conteúdo da tabela final."""
    spec = TABLES[name]
    columns = ', '.join(spec['colunas'])
    conn.execute(text(f'CREATE TEMP TABLE nova ON COMMIT DROP AS SELECT {columns} FROM marts.{name} LIMIT 0;'))
    with conn.connection.cursor() as cursor, cursor.copy(f'COPY nova ({columns}) FROM STDIN') as copy:
        for row in frame.astype(object).where(frame.notna(), None).itertuples(index=False, name=None):
            copy.write_row(row)
    conn.execute(text('ANALYZE nova;'))
    new, changed = count_changes(conn, name, spec)
    conn.execute(text(f'TRUNCATE marts.{name};'))
    conn.execute(text(f'INSERT INTO marts.{name} ({columns}) SELECT {columns} FROM nova;'))
    conn.execute(text('DROP TABLE nova;'))
    conn.execute(text(f'ANALYZE marts.{name};'))
    return new, changed


def midnight_utc(day):
    return datetime(day.year, day.month, day.day, tzinfo=timezone.utc)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--pasta', type=Path, help='carrega os arquivos desta pasta, sem baixar')
    args = parser.parse_args()

    folder = args.pasta or RAW
    if not args.pasta:
        print('Baixando os arquivos publicados no GitHub...')
        download(folder)
    frames = {name: check(name, read_table(name, folder)) for name in TABLES}

    executed_at = datetime.now(timezone.utc)
    with get_engine().begin() as conn:
        conn.connection.execute(CREATE.read_text(encoding='utf-8'))
        conn.execute(INSERT_SOURCE, {'sigla': SOURCE})
        for name, frame in frames.items():
            spec = TABLES[name]
            new, changed = replace_table(conn, name, frame)
            days = frame[spec['periodo']] if spec['periodo'] else None
            register_load(conn, executed_at=executed_at, source=SOURCE, script='etl/load_grid.py',
                          path=folder / spec['arquivo'], rows=range(len(frame)), new=range(new),
                          changed=range(changed),
                          start=midnight_utc(days.min()) if days is not None else None,
                          end=midnight_utc(days.max()) if days is not None else None)
            print(f'marts.{name}: {len(frame)} linhas ({new} novas, {changed} alteradas)')
    last = frames['grade_chuva_diaria_regiao']['data'].max()
    print(f'Chuva em grade até {last:%d/%m/%Y}.')


if __name__ == '__main__':
    main()
