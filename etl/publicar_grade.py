"""Gera os arquivos públicos da chuva em grade a partir das tabelas finais do dbt (ADR 0010, #150).

No GitHub Actions, lê o BigQuery depois que os testes do dbt passaram. Com --origem postgres, lê um banco local:
é assim que os PRs testam o caminho inteiro sem a nuvem.
"""
import argparse
from pathlib import Path

from etl.grade_publicada import TABLES, check, prepare, write_table


def read_bigquery(name, project):
    """Lê a tabela inteira pela listagem de linhas, que não conta como consulta."""
    from google.cloud import bigquery
    client = bigquery.Client(project=project)
    return client.list_rows(f'{project}.marts.{name}').to_arrow(create_bqstorage_client=False).to_pandas()


def read_postgres(name):
    import pandas as pd

    from etl.db import get_engine
    return pd.read_sql_table(name, get_engine(), schema='marts')


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--destino', type=Path, required=True)
    parser.add_argument('--origem', choices=['bigquery', 'postgres'], default='bigquery')
    parser.add_argument('--projeto', default='chuva-es-lab')
    args = parser.parse_args()

    args.destino.mkdir(parents=True, exist_ok=True)
    for name in TABLES:
        source = read_postgres(name) if args.origem == 'postgres' else read_bigquery(name, args.projeto)
        frame = check(name, prepare(name, source))
        path = write_table(name, frame, args.destino)
        print(f'{path.name}: {len(frame)} linhas, {path.stat().st_size / 1e6:.1f} MB')


if __name__ == '__main__':
    main()
