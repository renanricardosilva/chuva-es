"""Carga dos índices do El Niño e da La Niña do CPC/NOAA (RONI e ONI), conforme a ADR 0008."""
from datetime import date, datetime, timezone
from pathlib import Path

import pandas as pd
from sqlalchemy import text

from etl.db import get_engine
from etl.manifesto import register_load, split_changes

RAW = Path('data/raw/enso')

# Arquivos do CPC/NOAA, com a data do download no nome (ver data/reference/README.md)
INDICES = [
    {
        'codigo': 'RONI',
        'nome': 'Relative Oceanic Niño Index',
        'unidade': '°C',
        'descricao': 'Índice oficial do CPC desde 01/02/2026: média móvel de 3 meses da anomalia '
                     'relativa da TSM na região Niño 3.4 (ERSSTv6, base 1991–2020), menos a média '
                     'dos trópicos (20°N–20°S), reescalada para a amplitude do índice tradicional.',
        'arquivo': RAW / 'roni_2026-12-14.txt',
    },
    {
        'codigo': 'ONI',
        'nome': 'Oceanic Niño Index',
        'unidade': '°C',
        'descricao': 'Índice tradicional do CPC: média móvel de 3 meses da anomalia da TSM na região '
                     'Niño 3.4 (ERSSTv6, períodos-base de 30 anos centrados, atualizados a cada 5 anos).',
        'arquivo': RAW / 'oni_2026-12-14.txt',
    },
]

# Trimestres móveis na ordem do calendário: o mês central de cada um é o seu número de ordem
SEASONS = ['DJF', 'JFM', 'FMA', 'MAM', 'AMJ', 'MJJ', 'JJA', 'JAS', 'ASO', 'SON', 'OND', 'NDJ']

INSERT_SOURCE = text("""
    INSERT INTO dim_fonte (sigla, nome, url)
    VALUES ('CPC/NOAA', 'Climate Prediction Center (NOAA)', 'https://www.cpc.ncep.noaa.gov')
    ON CONFLICT (sigla) DO NOTHING;
""")

UPSERT_INDEX = text("""
    INSERT INTO dim_indice (codigo, nome, unidade, descricao, id_fonte)
    VALUES (:codigo, :nome, :unidade, :descricao,
            (SELECT id_fonte FROM dim_fonte WHERE sigla = 'CPC/NOAA'))
    ON CONFLICT (codigo) DO UPDATE SET
        nome = EXCLUDED.nome,
        unidade = EXCLUDED.unidade,
        descricao = EXCLUDED.descricao;
""")

SELECT_EXISTING = text("""
    SELECT f.mes_central, f.valor::float8
    FROM f_indice_climatico AS f
    JOIN dim_indice AS i USING (id_indice)
    WHERE i.codigo = :codigo;
""")

# Os valores mais recentes são estimativas e mudam por até dois meses: a carga atualiza o que já existe
UPSERT_VALUE = text("""
    INSERT INTO f_indice_climatico (id_indice, mes_central, trimestre, valor)
    VALUES ((SELECT id_indice FROM dim_indice WHERE codigo = :codigo),
            :mes_central, :trimestre, :valor)
    ON CONFLICT (id_indice, mes_central) DO UPDATE SET
        trimestre = EXCLUDED.trimestre,
        valor = EXCLUDED.valor;
""")

SUMMARY = text("""
    SELECT i.codigo, count(*), min(f.mes_central), max(f.mes_central)
    FROM f_indice_climatico AS f
    JOIN dim_indice AS i USING (id_indice)
    GROUP BY i.codigo
    ORDER BY i.codigo;
""")


def central_month(season, year):
    """Mês central de um trimestre móvel, no ano do arquivo do CPC.

    No CPC, o ano de um trimestre é o do seu mês central: DJF 2016 é dez/2015 a fev/2016
    (centro em janeiro de 2016), e NDJ 2015 é nov/2015 a jan/2016 (centro em dezembro de 2015).
    """
    return date(year, SEASONS.index(season) + 1, 1)


def read_index(path):
    """Lê um arquivo de índice do CPC (colunas SEAS, YR e ANOM; o ONI traz também TOTAL)."""
    table = pd.read_csv(path, sep=r'\s+')
    return [
        {
            'trimestre': row.SEAS,
            'mes_central': central_month(row.SEAS, int(row.YR)),
            'valor': round(float(row.ANOM), 2),
        }
        for row in table.itertuples(index=False)
    ]


def midnight_utc(day):
    """Data como momento em UTC, para as colunas de período do manifesto."""
    return datetime(day.year, day.month, day.day, tzinfo=timezone.utc)


def main():
    engine = get_engine()
    executed_at = datetime.now(timezone.utc)
    with engine.begin() as conn:
        conn.execute(INSERT_SOURCE)
        for index in INDICES:
            values = read_index(index['arquivo'])
            conn.execute(UPSERT_INDEX, {k: v for k, v in index.items() if k != 'arquivo'})
            existing = dict(conn.execute(SELECT_EXISTING, {'codigo': index['codigo']}).all())
            new, changed = split_changes(existing, values, key=lambda row: row['mes_central'])
            if new or changed:
                conn.execute(UPSERT_VALUE, [{'codigo': index['codigo'], **v} for v in new + changed])
            months = [v['mes_central'] for v in values]
            register_load(conn, executed_at=executed_at, source='CPC/NOAA', script='etl/load_indices.py',
                          path=index['arquivo'], rows=values, new=new, changed=changed,
                          start=midnight_utc(min(months)), end=midnight_utc(max(months)))
            print(f"{index['codigo']}: {len(values)} trimestres lidos de {index['arquivo']} "
                  f"({len(new)} novos, {len(changed)} alterados)")
        summary = conn.execute(SUMMARY).all()

    print('No banco:')
    for codigo, total, first, last in summary:
        print(f'  {codigo}: {total} trimestres, de {first:%m/%Y} a {last:%m/%Y} (mês central)')


if __name__ == '__main__':
    main()
