"""Destinos das coletas: uma pasta no computador ou o Google Cloud (Cloud Storage e BigQuery)."""
import io
from pathlib import Path

import pandas as pd


class LocalStore:
    """Pasta no computador, para testar sem a nuvem."""

    def __init__(self, root):
        self.root = Path(root)

    def read(self, path):
        target = self.root / path
        return pd.read_parquet(target) if target.exists() else None

    def write(self, path, frame):
        target = self.root / path
        target.parent.mkdir(parents=True, exist_ok=True)
        frame.to_parquet(target, index=False)


class CloudStore:
    """Bucket do Google Cloud Storage."""

    def __init__(self, bucket):
        from google.cloud import storage
        self.bucket = storage.Client().bucket(bucket)

    def read(self, path):
        from google.cloud.exceptions import NotFound
        try:
            return pd.read_parquet(io.BytesIO(self.bucket.blob(path).download_as_bytes()))
        except NotFound:
            return None

    def write(self, path, frame):
        buffer = io.BytesIO()
        frame.to_parquet(buffer, index=False)
        self.bucket.blob(path).upload_from_string(buffer.getvalue(), 'application/octet-stream')


class BigQueryTables:
    """Tabelas do BigQuery, carregadas dos arquivos do bucket (a carga é gratuita)."""

    def __init__(self, dataset, bucket):
        from google.cloud import bigquery
        self.bq = bigquery
        self.dataset, self.bucket = dataset, bucket
        self.client = bigquery.Client(project=dataset.split('.')[0])
        self.location = self.client.get_dataset(dataset).location

    def load(self, table, path, *, month=None, partition=None, cluster=None, description=None):
        """Troca a tabela pelo conteúdo dos arquivos; com `month`, troca só a partição desse mês.

        A descrição leva a fonte e a licença para junto do dado.
        """
        config = self.bq.LoadJobConfig(
            source_format=self.bq.SourceFormat.PARQUET,
            write_disposition=self.bq.WriteDisposition.WRITE_TRUNCATE)
        if partition:
            config.time_partitioning = self.bq.TimePartitioning(
                type_=self.bq.TimePartitioningType.MONTH, field=partition)
        if cluster:
            config.clustering_fields = [cluster]
        suffix = f'${month[0]}{month[1]:02d}' if month else ''
        self.client.load_table_from_uri(
            f'gs://{self.bucket}/{path}', f'{self.dataset}.{table}{suffix}',
            job_config=config, location=self.location).result()
        if description:
            loaded = self.client.get_table(f'{self.dataset}.{table}')
            if loaded.description != description:
                loaded.description = description
                self.client.update_table(loaded, ['description'])


def open_destination(destination, dataset=None):
    """Abre o destino e devolve (arquivos, tabelas); tabelas é None fora do BigQuery."""
    if not destination.startswith('gs://'):
        if dataset:
            raise SystemExit('--tabela exige um destino gs://')
        return LocalStore(destination), None
    bucket = destination.removeprefix('gs://').strip('/')
    return CloudStore(bucket), BigQueryTables(dataset, bucket) if dataset else None
