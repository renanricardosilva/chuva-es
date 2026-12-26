"""Carga das medições horárias do INMET na tabela f_medicao (formato longo)."""
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

import pandas as pd
from sqlalchemy import text

from etl.db import get_engine
from etl.inmet import read_inmet, read_station_code, to_long
from etl.manifesto import register_load, split_changes

SELECT_STATION = text("""
    SELECT e.id_estacao
    FROM dim_estacao AS e
    JOIN dim_fonte AS f USING (id_fonte)
    WHERE f.sigla = 'INMET' AND e.codigo = :codigo;
""")

SELECT_VARIABLES = text("SELECT codigo, id_variavel FROM dim_variavel;")

# O que o banco já tem da estação, no período do arquivo. O horário sai em UTC e sem fuso: no fuso de Vitória,
# a hora que se repete no fim do horário de verão nunca é igual à mesma hora em UTC para o Python (PEP 495),
# e a linha pareceria nova.
SELECT_EXISTING = text("""
    SELECT id_variavel, data_hora_utc AT TIME ZONE 'UTC', valor::float8
    FROM f_medicao
    WHERE id_estacao = :id_estacao
      AND data_hora_utc BETWEEN :inicio AND :fim;
""")

UPSERT_MEASUREMENT = text("""
    INSERT INTO f_medicao (id_estacao, id_variavel, data_hora_utc, valor)
    VALUES (:id_estacao, :id_variavel, :data_hora_utc, :valor)
    ON CONFLICT (id_estacao, id_variavel, data_hora_utc)
    DO UPDATE SET valor = EXCLUDED.valor;
""")

INMET_DIR = Path('data/raw/inmet')

# A chuva mensal (sql/04_views.sql) e a diária (sql/06_views_enso.sql) por estação são views materializadas:
# precisam ser atualizadas depois de cada carga, senão o painel, os mapas e a análise mostram os dados antigos.
# Na primeira carga elas ainda não existem.
MATVIEWS = {
    'vw_chuva_mensal_estacao': 'sql/04_views.sql',
    'vw_chuva_diaria_estacao': 'sql/06_views_enso.sql',
}
MATVIEW_EXISTS = text("SELECT EXISTS (SELECT 1 FROM pg_matviews WHERE matviewname = :name);")

SUMMARY = text("""
    SELECT e.codigo, e.nome,
           extract(year FROM m.data_hora_utc AT TIME ZONE 'UTC')::int AS ano,
           count(*) FILTER (WHERE v.codigo = 'precipitacao') AS horas,
           count(*) FILTER (WHERE v.codigo = 'precipitacao' AND m.valor IS NULL) AS sem_chuva,
           count(*) FILTER (WHERE v.codigo = 'temperatura_ar' AND m.valor IS NULL) AS sem_temperatura
    FROM f_medicao AS m
    JOIN dim_estacao AS e USING (id_estacao)
    JOIN dim_variavel AS v USING (id_variavel)
    GROUP BY e.codigo, e.nome, ano
    ORDER BY e.codigo, ano;
""")

def load_file(conn, path, variable_ids, executed_at):
    """Carrega um arquivo do INMET na f_medicao e registra a carga no manifesto.

    Grava só as linhas novas ou com valor diferente do que está no banco. Devolve quantas linhas
    o arquivo tem, quantas são novas e quantas mudaram.
    """
    code = read_station_code(path)
    station_id = conn.execute(SELECT_STATION, {'codigo': code}).scalar_one_or_none()
    if station_id is None:
        raise ValueError(f'Estação {code} não cadastrada em dim_estacao: {path}')

    df = to_long(read_inmet(path))
    rows = [
        {
            'id_estacao': station_id,
            'id_variavel': variable_ids[row.variavel],
            'data_hora_utc': row.data_hora_utc.to_pydatetime(),
            'valor': None if pd.isna(row.valor) else float(row.valor),
        }
        for row in df.itertuples(index=False)
    ]
    start = min(row['data_hora_utc'] for row in rows)
    end = max(row['data_hora_utc'] for row in rows)
    existing = {
        (variable_id, moment): value
        for variable_id, moment, value in conn.execute(
            SELECT_EXISTING, {'id_estacao': station_id, 'inicio': start, 'fim': end}
        )
    }
    new, changed = split_changes(
        existing, rows, key=lambda row: (row['id_variavel'], row['data_hora_utc'].replace(tzinfo=None))
    )
    if new or changed:
        conn.execute(UPSERT_MEASUREMENT, new + changed)
    register_load(conn, executed_at=executed_at, source='INMET', script='etl/load_measurements.py',
                  path=path, rows=rows, new=new, changed=changed, start=start, end=end)
    return len(rows), len(new), len(changed)


def main():
    """Carrega os arquivos indicados na linha de comando ou, se nenhum for indicado, todos de data/raw/inmet."""
    paths = [Path(arg) for arg in sys.argv[1:]] or sorted(INMET_DIR.glob('*.CSV'))

    engine = get_engine()
    start = time.perf_counter()
    executed_at = datetime.now(timezone.utc)  # o mesmo para todos os arquivos desta execução
    with engine.connect() as conn:
        variable_ids = dict(conn.execute(SELECT_VARIABLES).all())

    total = total_new = total_changed = 0
    for i, path in enumerate(paths, start=1):
        with engine.begin() as conn:  # uma transação por arquivo
            count, new, changed = load_file(conn, path, variable_ids, executed_at)
        total += count
        total_new += new
        total_changed += changed
        print(f'[{i}/{len(paths)}] {path.name}: {count} linhas ({new} novas, {changed} alteradas)')

    with engine.begin() as conn:
        for matview, script in MATVIEWS.items():
            if conn.execute(MATVIEW_EXISTS, {'name': matview}).scalar():
                conn.execute(text(f'REFRESH MATERIALIZED VIEW {matview};'))
                conn.execute(text(f'ANALYZE {matview};'))  # estatísticas atualizadas para o planejador
                print(f'\n{matview} atualizada (REFRESH MATERIALIZED VIEW e ANALYZE).')
            else:
                print(f'\n{matview} ainda não existe: será criada por {script}.')

    elapsed = time.perf_counter() - start
    print(f'\nArquivos carregados: {len(paths)}')
    print(f'Linhas lidas: {total} | novas: {total_new} | alteradas: {total_changed} | tempo: {elapsed:.0f} s\n')

    with engine.connect() as conn:
        summary = conn.execute(SUMMARY).all()
    print('Situação da f_medicao por estação e ano (horas sem registro):')
    current = None
    for codigo, nome, ano, horas, sem_chuva, sem_temperatura in summary:
        if codigo != current:
            print(f'\n  {codigo} {nome}')
            current = codigo
        print(f'    {ano}: {horas:>5} h | sem chuva: {sem_chuva:>5} | sem temperatura: {sem_temperatura:>5}')

    if total_new or total_changed:
        # As tabelas de marts não se atualizam sozinhas: sem o dbt build, o painel mostraria o dado antigo sem avisar
        print('\nATENÇÃO: os dados mudaram. Rode o `dbt build` (dentro de dbt/) antes de atualizar o painel ou o boletim.')


if __name__ == '__main__':
    main()