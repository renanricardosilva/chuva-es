"""Procura trechos em que a estação registrou zero por muitos dias enquanto chovia em volta (ADR 0006, #153).

Compara a chuva horária das estações com a grade do MERGE no município (marts.grade_chuva_diaria_regiao, trazida
pelo etl/load_grid.py) e lista o que a regra aponta. Rode depois de cada carga das medições. O script só mostra:
quem confere os trechos e os escreve no sql/03b_trechos_suspeitos.sql é uma pessoa.
"""
import pandas as pd

MIN_DAYS = 10       # dias medidos com zero, em sequência
MIN_GRID_MM = 20    # chuva da grade nesses dias
MIN_GRID_DAYS = 3   # dias em que a grade passou de 1 mm: um temporal isolado pode não ter caído na estação
MIN_MEASURED = 0.75  # parte dos dias do trecho que a estação mediu

# O dia do MERGE vai das 13h UTC da véspera às 12h da data; só entram dias com as 24 horas
DAILY = """
    WITH estacao AS (
        SELECT e.codigo, mu.id_municipio, ((m.data_hora_utc AT TIME ZONE 'UTC') + interval '11 hours')::date AS data,
               sum(m.valor)::float8 AS estacao_mm
        FROM f_medicao AS m
        JOIN dim_variavel  AS v  USING (id_variavel)
        JOIN dim_estacao   AS e  USING (id_estacao)
        JOIN dim_fonte     AS f  USING (id_fonte)
        JOIN dim_municipio AS mu USING (id_municipio)
        WHERE v.codigo = 'precipitacao' AND f.sigla = 'INMET'
        GROUP BY e.codigo, mu.id_municipio, data
        HAVING count(m.valor) = 24
    )
    SELECT s.codigo, g.regiao AS municipio, s.data, s.estacao_mm, g.chuva_mm AS grade_mm
    FROM estacao AS s
    JOIN marts.grade_chuva_diaria_regiao AS g
      ON g.nivel = 'município' AND g.id_municipio = s.id_municipio AND g.data = s.data
    ORDER BY s.codigo, s.data;
"""

REVIEWED = """
    SELECT codigo_estacao AS codigo, inicio_utc, fim_utc FROM trecho_suspeito WHERE sigla_fonte = 'INMET';
"""


def find_stretches(daily):
    """Aplica a regra. `daily`: codigo, municipio, data, estacao_mm e grade_mm, um dia medido por linha."""
    found = []
    for (code, town), days in daily.sort_values('data').groupby(['codigo', 'municipio']):
        dry = days['estacao_mm'].eq(0)
        run = (dry != dry.shift()).cumsum()
        for _, stretch in days[dry].groupby(run[dry]):
            start, end = stretch['data'].iloc[0], stretch['data'].iloc[-1]
            wet = stretch['grade_mm'] >= 1
            if (len(stretch) >= MIN_DAYS and stretch['grade_mm'].sum() >= MIN_GRID_MM and wet.sum() >= MIN_GRID_DAYS
                    and len(stretch) / ((end - start).days + 1) >= MIN_MEASURED):
                found.append({'codigo': code, 'municipio': town, 'inicio': start, 'fim': end, 'dias_zero': len(stretch),
                              'grade_mm': round(stretch['grade_mm'].sum(), 1), 'grade_dias': int(wet.sum())})
    return pd.DataFrame(found, columns=['codigo', 'municipio', 'inicio', 'fim', 'dias_zero', 'grade_mm', 'grade_dias'])


def mark_reviewed(found, reviewed):
    """Marca os trechos que já estão inteiros na lista conferida."""
    def covered(row):
        start = pd.Timestamp(row['inicio'], tz='UTC') - pd.Timedelta(hours=11)
        end = pd.Timestamp(row['fim'], tz='UTC') + pd.Timedelta(hours=12)
        same = reviewed[reviewed['codigo'] == row['codigo']]
        return bool(((same['inicio_utc'] <= start) & (same['fim_utc'] >= end)).any())
    return found.assign(conferido=[covered(row) for _, row in found.iterrows()])


def main():
    from sqlalchemy import text  # aqui, para a regra poder ser testada sem o banco

    from etl.db import get_engine

    with get_engine().connect() as conn:
        daily = pd.read_sql(text(DAILY), conn, parse_dates=['data'])
        reviewed = pd.read_sql(text(REVIEWED), conn)
    for column in ('inicio_utc', 'fim_utc'):
        reviewed[column] = pd.to_datetime(reviewed[column], utc=True)
    if daily.empty:
        raise SystemExit('Sem dias para comparar: rode antes o etl.load_measurements e o etl.load_grid.')
    found = mark_reviewed(find_stretches(daily), reviewed)
    pending = found[~found['conferido']]
    print(f'{len(found)} trechos pela regra, {len(pending)} fora da lista (sql/03b_trechos_suspeitos.sql).')
    if len(found):
        print(found.to_string(index=False))


if __name__ == '__main__':
    main()
