"""Coleta da chuva diária do MERGE para o ES, do servidor do INPE ao Google Cloud (ADR 0010).

Uso no GitHub Actions (na nuvem) ou no computador (numa pasta):

    python -m etl.coleta_merge --destino gs://chuva-es-lab-dados --tabela chuva-es-lab.fontes
    python -m etl.coleta_merge --destino saida --meses 1 --maximo 3

A cada execução, compara a lista de arquivos do servidor com o manifesto e baixa o que é novo ou foi
regravado: o INPE refaz dias antigos (em 25/11/2026, regravou outubro e novembro inteiros).
Os dias que faltaram numa execução entram na seguinte, sem tratamento especial.
"""
import argparse
import hashlib
import io
import logging
import sys
import tarfile
import tempfile
import time
from collections import defaultdict
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

import pandas as pd
import requests

from etl.merge_inpe import (COLUMNS, FIRST_DAY, PACKAGE_URL, compare_days, file_name, month_url,
                            parse_day, parse_listing, read_day)

USER_AGENT = 'chuva-es (projeto aberto; https://github.com/renanricardosilva/chuva-es)'
MANIFEST = 'merge/manifesto.parquet'
MANIFEST_COLUMNS = ['data', 'arquivo', 'origem', 'sha256', 'bytes', 'modificado_em', 'coletado_em',
                    'situacao', 'celulas_alteradas', 'maior_diferenca_mm']
MAX_DELAY_DAYS = 3  # sem dia novo por mais tempo que isso, a execução termina com erro
log = logging.getLogger('coleta_merge')


def month_path(year, month):
    return f'merge/es/{year}/merge_es_{year}-{month:02d}.parquet'


# --- onde os arquivos ficam ---------------------------------------------------------------------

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

    def _load(self, table, uri, partitioned):
        config = self.bq.LoadJobConfig(
            source_format=self.bq.SourceFormat.PARQUET,
            write_disposition=self.bq.WriteDisposition.WRITE_TRUNCATE)
        if partitioned:
            config.time_partitioning = self.bq.TimePartitioning(
                type_=self.bq.TimePartitioningType.MONTH, field='data')
            config.clustering_fields = ['id_celula']
        self.client.load_table_from_uri(uri, f'{self.dataset}.{table}', job_config=config,
                                        location=self.location).result()

    def load_month(self, year, month):
        """Troca só o mês que mudou."""
        self._load(f'merge_diario${year}{month:02d}', f'gs://{self.bucket}/{month_path(year, month)}', True)

    def load_all(self):
        self._load('merge_diario', f'gs://{self.bucket}/merge/es/*.parquet', True)

    def load_manifest(self):
        self._load('merge_manifesto', f'gs://{self.bucket}/{MANIFEST}', False)


# --- manifesto ----------------------------------------------------------------------------------

def read_manifest(store):
    manifest = store.read(MANIFEST)
    return pd.DataFrame(columns=MANIFEST_COLUMNS) if manifest is None else manifest


def last_versions(manifest):
    """Última versão registrada de cada dia: {dia: (modificado_em, sha256)}."""
    latest = manifest.drop_duplicates('data', keep='last')
    return {row.data: (row.modificado_em, row.sha256) for row in latest.itertuples()}


def pending_days(listing, known):
    """Dias novos ou regravados. A lista do servidor só tem minutos, por isso a comparação também."""
    def is_pending(day, modified):
        if day not in known:
            return True
        return known[day][0].replace(second=0, microsecond=0) != modified
    return sorted(day for day, modified in listing.items() if is_pending(day, modified))


def manifest_row(day, content, source, modified, previous_sha, change=None):
    digest = hashlib.sha256(content).hexdigest()
    if previous_sha is None:
        status = 'novo'
    else:
        status = 'regravado_igual' if digest == previous_sha else 'alterado'
    cells, difference = change if change else (None, None)
    return {
        'data': day, 'arquivo': file_name(day), 'origem': source, 'sha256': digest,
        'bytes': len(content), 'modificado_em': modified, 'coletado_em': datetime.now(timezone.utc),
        'situacao': status, 'celulas_alteradas': cells, 'maior_diferenca_mm': difference,
    }


def append_manifest(store, manifest, rows):
    new = pd.DataFrame(rows, columns=MANIFEST_COLUMNS)
    combined = new if manifest.empty else pd.concat([manifest, new], ignore_index=True)
    # Tipos fixos: uma coluna toda vazia não pode mudar de tipo de uma execução para outra.
    combined = combined.astype({'bytes': 'int64', 'celulas_alteradas': 'Int64',
                                'maior_diferenca_mm': 'Float64'})
    for column in ('modificado_em', 'coletado_em'):
        combined[column] = pd.to_datetime(combined[column], utc=True).astype('datetime64[us, UTC]')
    store.write(MANIFEST, combined)
    return combined


# --- servidor do INPE ---------------------------------------------------------------------------

class Inpe:
    """Acesso ao servidor, com identificação, intervalo entre pedidos e novas tentativas."""

    def __init__(self, interval=1.0, attempts=4):
        self.session = requests.Session()
        self.session.headers['User-Agent'] = USER_AGENT
        self.interval, self.attempts = interval, attempts

    def get(self, url):
        """Conteúdo da URL, ou None se ela não existir."""
        for attempt in range(1, self.attempts + 1):
            time.sleep(self.interval if attempt == 1 else 10 * attempt)
            try:
                response = self.session.get(url, timeout=60)
                if response.status_code == 404:
                    return None
                response.raise_for_status()
                return response.content
            except requests.RequestException as error:
                log.warning('%s: tentativa %d de %d falhou (%s)', url, attempt, self.attempts, error)
        raise RuntimeError(f'O servidor não respondeu: {url}')

    def listing(self, year, month):
        html = self.get(f'{month_url(year, month)}/')
        return parse_listing(html.decode('utf-8', 'replace')) if html else {}

    def download_package(self, target):
        """Baixa o pacote histórico para um arquivo, continuando de onde parou se a conexão cair."""
        for attempt in range(1, self.attempts + 1):
            start = target.stat().st_size if target.exists() else 0
            try:
                with self.session.get(PACKAGE_URL, headers={'Range': f'bytes={start}-'}, stream=True,
                                      timeout=120) as response:
                    response.raise_for_status()
                    if start and response.status_code != 206:
                        start = 0  # o servidor mandou o arquivo inteiro de novo
                    total = start + int(response.headers['Content-Length'])
                    with open(target, 'ab' if start else 'wb') as file:
                        for block in response.iter_content(1 << 20):
                            file.write(block)
                if target.stat().st_size == total:
                    return
            except requests.RequestException as error:
                log.warning('pacote: tentativa %d falhou (%s)', attempt, error)
            time.sleep(10 * attempt)
        raise RuntimeError('Não foi possível baixar o pacote histórico inteiro')


# --- coleta -------------------------------------------------------------------------------------

def recent_months(today, count):
    """Os últimos `count` meses, do mais antigo ao atual; todos, desde 1998, se count for None."""
    months = pd.period_range(FIRST_DAY, today, freq='M')
    selected = months if count is None else months[-count:]
    return [(period.year, period.month) for period in selected]


def save_month(store, tables, year, month, current, new_days):
    """Junta os dias novos ao arquivo do mês, no lugar das versões antigas, e atualiza a tabela."""
    frames = list(new_days.values())
    if current is not None:
        frames.insert(0, current[~current['data'].isin(new_days)])
    frame = pd.concat(frames, ignore_index=True)[COLUMNS].sort_values(['data', 'id_celula'], ignore_index=True)
    if frame.duplicated(['data', 'id_celula']).any():
        raise ValueError(f'{year}-{month:02d}: célula repetida no mesmo dia')
    store.write(month_path(year, month), frame)
    if tables:
        tables.load_month(year, month)


def collect(store, tables, inpe, months, limit):
    """Baixa o que falta nos meses pedidos. Devolve a lista de erros, um por dia que não entrou."""
    manifest = read_manifest(store)
    errors, downloaded = [], 0
    for year, month in months:
        known = last_versions(manifest)
        listing = inpe.listing(year, month)
        if not listing:
            log.warning('%d-%02d: nenhum arquivo na lista do servidor', year, month)
        days = pending_days(listing, known)[:max(limit - downloaded, 0)]
        if not days:
            continue

        current = store.read(month_path(year, month))
        new_days, rows = {}, []
        for day in days:
            downloaded += 1
            try:
                content = inpe.get(f'{month_url(year, month)}/{file_name(day)}')
                if content is None:
                    raise ValueError(f'{day}: está na lista, mas o servidor não o encontrou')
                frame = read_day(content, day)
                previous = known.get(day, (None, None))[1]
                change = compare_days(current[current['data'] == day], frame) if previous else None
            except Exception as error:  # um dia com problema não impede os outros
                log.error('%s', error)
                errors.append(str(error))
                continue
            new_days[day] = frame
            rows.append(manifest_row(day, content, 'servidor', listing[day], previous, change))
        if not rows:
            continue

        # O manifesto vem por último: se algo falhar antes, a próxima execução refaz o mês.
        save_month(store, tables, year, month, current, new_days)
        manifest = append_manifest(store, manifest, rows)
        log.info('%d-%02d: %d dias (%s)', year, month, len(rows),
                 pd.Series([row['situacao'] for row in rows]).value_counts().to_dict())
        if downloaded >= limit:
            log.warning('limite de %d arquivos atingido: o resto fica para a próxima execução', limit)
            break
    if tables and downloaded:
        tables.load_manifest()
    return errors


def load_package(store, tables, inpe):
    """Primeira carga: a série de 1998 a 2024, num pacote único do INPE."""
    if not read_manifest(store).empty:
        raise SystemExit('Já existe uma série no destino: o pacote é só para a primeira carga.')
    months, rows = defaultdict(dict), []
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / 'pacote.tar.gz'
        log.info('baixando o pacote (cerca de 4 GB)')
        inpe.download_package(path)
        log.info('lendo o pacote')
        with tarfile.open(path, 'r|gz') as package:
            for member in package:
                day = parse_day(member.name)
                if day is None or not member.isfile():
                    continue
                content = package.extractfile(member).read()
                if day in months[day.year, day.month]:
                    raise ValueError(f'{day}: repetido no pacote')
                months[day.year, day.month][day] = read_day(content, day)
                modified = datetime.fromtimestamp(member.mtime, timezone.utc)
                rows.append(manifest_row(day, content, 'pacote', modified, None))
                if len(rows) % 1000 == 0:
                    log.info('%d dias lidos', len(rows))
    for (year, month), days in sorted(months.items()):
        save_month(store, None, year, month, None, days)
    if tables:
        tables.load_all()
    append_manifest(store, read_manifest(store), sorted(rows, key=lambda row: row['data']))
    if tables:
        tables.load_manifest()
    log.info('pacote: %d dias em %d meses', len(rows), len(months))


def missing_days(manifest):
    """Dias sem arquivo entre o primeiro e o último coletados."""
    if manifest.empty:
        return []
    have = set(manifest['data'])
    first, last = min(have), max(have)
    every = (first + timedelta(days=n) for n in range((last - first).days + 1))
    return [day for day in every if day not in have]


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--destino', required=True, help='gs://bucket ou uma pasta')
    parser.add_argument('--tabela', help='projeto.dataset do BigQuery (só com destino gs://)')
    parser.add_argument('--meses', default='4', help='quantos meses conferir, ou "todos"')
    parser.add_argument('--maximo', type=int, default=1500, help='limite de arquivos por execução')
    parser.add_argument('--intervalo', type=float, default=1.0, help='segundos entre pedidos')
    parser.add_argument('--pacote', action='store_true', help='primeira carga, com o pacote de 1998 a 2024')
    args = parser.parse_args(argv)
    logging.basicConfig(level=logging.INFO, format='%(asctime)s %(levelname)s %(message)s', stream=sys.stdout)

    inpe, tables = Inpe(args.intervalo), None
    if args.destino.startswith('gs://'):
        bucket = args.destino.removeprefix('gs://').strip('/')
        store = CloudStore(bucket)
        tables = BigQueryTables(args.tabela, bucket) if args.tabela else None
    elif args.tabela:
        parser.error('--tabela exige um destino gs://')
    else:
        store = LocalStore(args.destino)

    if args.pacote:
        load_package(store, tables, inpe)
    today = datetime.now(timezone.utc).date()
    months = recent_months(today, None if args.meses == 'todos' else int(args.meses))
    errors = collect(store, tables, inpe, months, args.maximo)

    manifest = read_manifest(store)
    if manifest.empty:
        raise SystemExit('Nada foi coletado.')
    last, missing = max(manifest['data']), missing_days(manifest)
    log.info('série: %s a %s, %d dias, %d faltando%s', min(manifest['data']), last,
             manifest['data'].nunique(), len(missing), f' ({missing[:5]}...)' if missing else '')
    if errors:
        raise SystemExit(f'{len(errors)} dia(s) com erro, listados acima.')
    if (today - last).days > MAX_DELAY_DAYS:
        raise SystemExit(f'O último dia é {last}: o INPE atrasou, ou a coleta deixou de achar os arquivos.')


if __name__ == '__main__':
    main()
