"""Coleta da previsão de chuva do ECMWF para o ES, das cópias em nuvem ao Google Cloud (ADR 0010).

    python -m etl.coleta_ecmwf --destino gs://chuva-es-lab-dados --tabela chuva-es-lab.fontes
    python -m etl.coleta_ecmwf --destino saida --desde 2026-12-28 --ate 2026-12-28

Guarda, da rodada das 0h UTC de cada dia, dois modelos: o IFS (físico) e o AIFS (inteligência
artificial). Para cada um, a chuva prevista e a chance de passar de alguns limites em 24 horas,
calculada pelo próprio ECMWF com as 50 simulações do conjunto. Nada é recalculado aqui.

Os dias seguem a janela do MERGE, das 12h às 12h UTC: na rodada do dia R, o dia R+1 vai do prazo de
12 h ao de 36 h, e o último, R+14, do prazo de 324 h ao de 348 h.
"""
import argparse
import json
import logging
import random
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from datetime import date, datetime, timedelta, timezone
from itertools import combinations

import eccodes
import numpy as np
import pandas as pd
import requests

from etl.nuvem import open_destination

# Cópias oficiais, com os mesmos arquivos. A da AWS responde 503 ("devagar") com frequência: é a reserva.
MIRRORS = ('https://storage.googleapis.com/ecmwf-open-data',
           'https://ecmwf-forecasts.s3.eu-central-1.amazonaws.com')
USER_AGENT = 'chuva-es (projeto aberto; https://github.com/renanricardosilva/chuva-es)'
MANIFEST = 'ecmwf/manifesto.parquet'
CREDIT = ('Previsão de chuva: ECMWF, dados abertos (IFS e AIFS, rodada das 0h UTC), CC BY 4.0, recortada para '
          'o ES pelo projeto chuva-es. As probabilidades são do conjunto do ECMWF. O dia previsto vai das 12h UTC '
          'da véspera às 12h UTC da data. O ECMWF não responde pelo uso destes dados.')
LAYOUT = {'partition': 'rodada', 'cluster': 'modelo', 'description': CREDIT}

# Modelo → (pasta da previsão única, pasta do conjunto)
MODELS = {'IFS': ('ifs', 'ifs'), 'AIFS': ('aifs-single', 'aifs-ens')}
THRESHOLDS = (1, 5, 10, 20, 50)  # mm em 24 h
DAYS = 14
STEPS = [12 + 24 * n for n in range(DAYS + 1)]  # 12, 36, ..., 348 h

# Pontos de 0,25° que cobrem o ES continental, com folga para interpolar até a borda
ES_LAT, ES_LON, STEP = (-21.50, -17.75), (-42.00, -39.50), 0.25
ES_POINTS = 16 * 11
COLUMNS = ['rodada', 'modelo', 'data', 'prazo_dias', 'latitude', 'longitude', 'chuva_mm',
           *(f'prob_{limit}mm' for limit in THRESHOLDS)]
TO_MM = {'m': 1000.0, 'mm': 1.0, 'kg m**-2': 1.0}

log = logging.getLogger('coleta_ecmwf')


class NotPublished(Exception):
    """A rodada, ou parte dela, não está na cópia."""


class Mirror:
    """Leitura das cópias, um trecho de arquivo por vez. Cada nova tentativa troca de cópia."""

    def __init__(self, attempts=8, wait=2):
        self.attempts, self.wait = attempts, wait
        self.local = threading.local()

    def get(self, path, start=None, length=None):
        """Conteúdo do arquivo, ou só o trecho de `length` bytes a partir de `start`."""
        return self._request(path, start, length).content

    def size(self, path):
        """Tamanho do arquivo inteiro, lido no cabeçalho de um pedido de um byte."""
        return int(self._request(path, 0, 1).headers['Content-Range'].rsplit('/', 1)[1])

    def _request(self, path, start, length):
        if not hasattr(self.local, 'session'):
            self.local.session = requests.Session()
            self.local.session.headers['User-Agent'] = USER_AGENT
        headers = {} if start is None else {'Range': f'bytes={start}-{start + length - 1}'}
        reason, absent = None, set()
        for attempt in range(self.attempts):
            mirror = MIRRORS[attempt % len(MIRRORS)]
            if mirror in absent:
                continue
            if attempt:
                time.sleep(self.wait * attempt * random.uniform(0.5, 1.5))  # sem repetir todos juntos
            try:
                response = self.local.session.get(f'{mirror}/{path}', headers=headers, timeout=60)
                if response.status_code == 404:
                    absent.add(mirror)
                    if len(absent) == len(MIRRORS):
                        raise NotPublished(path)
                    continue
                response.raise_for_status()
                if start is not None and (response.status_code != 206 or len(response.content) != length):
                    raise requests.RequestException('o trecho recebido não tem o tamanho pedido')
                return response
            except requests.RequestException as error:
                reason = error
        raise RuntimeError(f'{path}: sem resposta depois de {self.attempts} tentativas ({reason})')


def run_file(run, folder, stream, name):
    return f'{run:%Y%m%d}/00z/{folder}/0p25/{stream}/{run:%Y%m%d}000000-{name}'


def block_shift(items, size, read):
    """Quanto somar às posições das probabilidades no índice, para achá-las no arquivo de dados.

    Quase sempre é zero. Mas, desde 21/10/2026, os arquivos de probabilidades do AIFS são três blocos
    emendados, médias (em), desvios (es) e probabilidades (ep), e o índice conta as posições de cada
    bloco a partir do zero. O começo do bloco é procurado nas combinações possíveis e confirmado no
    próprio arquivo: ali tem de haver um campo GRIB com o tamanho que o índice informa.
    """
    ends = {}
    for item in items:
        ends[item['type']] = max(ends.get(item['type'], 0), item['_offset'] + item['_length'])
    if max(ends.values()) == size:
        return 0
    if sum(ends.values()) != size:
        raise ValueError(f'o índice não corresponde ao arquivo de {size} bytes')
    others = [end for kind, end in ends.items() if kind != 'ep']
    last = max((item for item in items if item['type'] == 'ep'), key=lambda item: item['_offset'])
    for count in range(len(others) + 1):
        for before in combinations(others, count):
            header = read(last['_offset'] + sum(before), 16)
            if header[:4] == b'GRIB' and int.from_bytes(header[8:16]) == last['_length']:
                return sum(before)
    raise ValueError('as probabilidades não foram encontradas no arquivo')


def parse_index(content, size=None, read=None):
    """Índice do arquivo → {(variável, prazo): (posição, tamanho)}, só dos campos de superfície."""
    items = [json.loads(line) for line in content.decode('utf-8').splitlines()]
    shift = 0 if size is None else block_shift(items, size, read)
    return {(item['param'], item['step']): (item['_offset'] + (shift if item['type'] == 'ep' else 0), item['_length'])
            for item in items if item.get('levtype') == 'sfc' and 'number' not in item}


def read_field(content, run, variable, period):
    """Lê um campo GRIB2, confere a rodada, a variável e o período e devolve o recorte do ES e a unidade."""
    if not content.startswith(b'GRIB') or not content.endswith(b'7777'):
        raise ValueError(f'{run} {period}: o trecho recebido não é um campo GRIB inteiro')
    handle = eccodes.codes_new_from_message(content)
    try:
        def get(key):
            return eccodes.codes_get(handle, key)

        found = (get('dataDate'), get('dataTime'), get('shortName'), str(get('stepRange')))
        if found != (int(f'{run:%Y%m%d}'), 0, variable, period):
            raise ValueError(f'{run} {variable} {period}: o campo recebido é de {found}')
        rows, columns = get('Nj'), get('Ni')
        if abs(get('iDirectionIncrementInDegrees') - STEP) > 1e-6 or get('jScansPositively'):
            raise ValueError(f'{run}: a grade do ECMWF mudou')
        if get('numberOfMissing'):
            raise ValueError(f'{run} {period}: há pontos sem valor')
        lat = get('latitudeOfFirstGridPointInDegrees') - STEP * np.arange(rows)
        lon = get('longitudeOfFirstGridPointInDegrees') + STEP * np.arange(columns)
        lon = (lon + 180) % 360 - 180
        window = np.ix_((lat >= ES_LAT[0]) & (lat <= ES_LAT[1]), (lon >= ES_LON[0]) & (lon <= ES_LON[1]))
        values = eccodes.codes_get_values(handle).reshape(rows, columns)[window]
        if values.size != ES_POINTS:
            raise ValueError(f'{run}: o recorte do ES tem {values.size} pontos, e não {ES_POINTS}')
        return values, get('units')
    finally:
        eccodes.codes_release(handle)


def daily_rain(accumulated):
    """Chuva de cada dia, a partir da acumulada desde o início da rodada, em mm: {prazo: valores}.

    O arredondamento do arquivo pode deixar a diferença um pouco abaixo de zero; mais que isso é erro.
    """
    days = np.diff(np.stack([accumulated[step] for step in STEPS]), axis=0)
    if days.min() < -0.5:
        raise ValueError(f'a chuva acumulada diminui de um prazo para outro ({days.min():.2f} mm)')
    return days.clip(min=0)


def fetch_model(mirror, pool, run, model):
    """Baixa os campos de um modelo numa rodada e monta a tabela: uma linha por dia e ponto."""
    single, ensemble = MODELS[model]
    wanted = {}  # (medida, chave) → (arquivo, variável, período)
    for step in STEPS:
        wanted['chuva', step] = (run_file(run, single, 'oper', f'{step}h-oper-fc'), 'tp', str(step), f'0-{step}')
    for start in STEPS[:-1]:
        name = '240h-enfo-ep' if start + 24 <= 240 else '360h-enfo-ep'
        period = f'{start}-{start + 24}'
        for limit in THRESHOLDS:
            wanted[limit, start] = (run_file(run, ensemble, 'enfo', name), f'tpg{limit}', period, period)

    def read_index(file):
        content = mirror.get(f'{file}.index')
        if not file.endswith('-ep'):
            return parse_index(content)
        data = f'{file}.grib2'
        return parse_index(content, mirror.size(data), lambda start, length: mirror.get(data, start, length))
    files = sorted({item[0] for item in wanted.values()})
    indexes = dict(zip(files, pool.map(read_index, files), strict=True))

    def fetch(item):
        file, variable, step, period = item
        if (variable, step) not in indexes[file]:
            raise NotPublished(f'{file}: sem {variable} no prazo {step}')
        return read_field(mirror.get(f'{file}.grib2', *indexes[file][variable, step]), run, variable, period)
    fields = dict(zip(wanted, pool.map(fetch, wanted.values()), strict=True))

    accumulated = {}
    for step in STEPS:
        values, unit = fields['chuva', step]
        if unit not in TO_MM:
            raise ValueError(f'{run} {model}: unidade desconhecida para a chuva, {unit}')
        accumulated[step] = values * TO_MM[unit]
    rain = daily_rain(accumulated)

    # As latitudes vêm do norte para o sul, e as longitudes, de oeste para leste
    lat, lon = np.meshgrid(np.arange(ES_LAT[1], ES_LAT[0] - STEP / 2, -STEP),
                           np.arange(ES_LON[0], ES_LON[1] + STEP / 2, STEP), indexing='ij')
    frames = []
    for n, start in enumerate(STEPS[:-1]):
        frame = pd.DataFrame({
            'rodada': run, 'modelo': model, 'data': run + timedelta(days=n + 1),
            'prazo_dias': np.int16(n + 1), 'latitude': lat.ravel(), 'longitude': lon.ravel(),
            'chuva_mm': rain[n].ravel().round(3)})
        for limit in THRESHOLDS:
            values, unit = fields[limit, start]
            if unit != '%' or values.min() < 0 or values.max() > 100:
                raise ValueError(f'{run} {model}: probabilidade fora do esperado')
            frame[f'prob_{limit}mm'] = values.ravel().round(1)
        frames.append(frame)
    return pd.concat(frames, ignore_index=True)[COLUMNS]


def month_path(year, month):
    return f'ecmwf/es/{year}/previsao_es_{year}-{month:02d}.parquet'


def known_runs(manifest):
    return set() if manifest is None else set(manifest['rodada'])


def collect(store, tables, mirror, first, last, workers=8):
    """Guarda as rodadas que faltam entre `first` e `last`. Devolve as que não entraram e por quê."""
    manifest = store.read(MANIFEST)
    pending = [run.date() for run in pd.date_range(first, last) if run.date() not in known_runs(manifest)]
    failures = {}
    months = sorted({(run.year, run.month) for run in pending})
    with ThreadPoolExecutor(workers) as pool:
        for year, month in months:
            frames, rows = [], []
            for run in (run for run in pending if (run.year, run.month) == (year, month)):
                try:  # a rodada só entra completa, com os dois modelos
                    both = pd.concat([fetch_model(mirror, pool, run, model) for model in MODELS], ignore_index=True)
                except (NotPublished, RuntimeError, ValueError) as error:
                    log.warning('%s: não entrou (%s: %s)', run, type(error).__name__, error)
                    failures[run] = str(error)
                    continue
                frames.append(both)
                rows.append({'rodada': run, 'linhas': len(both), 'coletado_em': datetime.now(timezone.utc)})
            if not frames:
                continue
            current = store.read(month_path(year, month))
            if current is not None:  # uma execução interrompida pode ter deixado a rodada aqui
                frames.insert(0, current[~current['rodada'].isin([row['rodada'] for row in rows])])
            frame = pd.concat(frames, ignore_index=True).sort_values(
                ['rodada', 'modelo', 'data', 'latitude', 'longitude'], ignore_index=True)
            store.write(month_path(year, month), frame)
            if tables:
                tables.load('ecmwf_previsao', month_path(year, month), month=(year, month), **LAYOUT)
            # O manifesto vem por último: se algo falhar antes, a próxima execução refaz as rodadas.
            new = pd.DataFrame(rows)
            manifest = new if manifest is None else pd.concat([manifest, new], ignore_index=True)
            store.write(MANIFEST, manifest)
            log.info('%d-%02d: %d rodadas guardadas', year, month, len(rows))
    if tables and manifest is not None and len(pending) > len(failures):
        tables.load('ecmwf_manifesto', MANIFEST)
    return failures


def main(argv=None):
    now = datetime.now(timezone.utc)
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--destino', required=True, help='gs://bucket ou uma pasta')
    parser.add_argument('--tabela', help='projeto.dataset do BigQuery (só com destino gs://)')
    parser.add_argument('--desde', type=date.fromisoformat, default=now.date() - timedelta(days=10),
                        help='primeira rodada a conferir (padrão: dez dias atrás)')
    parser.add_argument('--ate', type=date.fromisoformat, default=now.date(), help='última rodada (padrão: hoje)')
    args = parser.parse_args(argv)
    logging.basicConfig(level=logging.INFO, format='%(asctime)s %(levelname)s %(message)s', stream=sys.stdout)

    store, tables = open_destination(args.destino, args.tabela)
    failures = collect(store, tables, Mirror(), args.desde, args.ate)
    runs = known_runs(store.read(MANIFEST))
    if not runs:
        raise SystemExit('Nenhuma rodada foi guardada.')
    log.info('previsões: %s a %s, %d rodadas', min(runs), max(runs), len(runs))
    # A rodada de hoje costuma estar completa às 8h UTC: antes das 10h, a falta dela não é erro.
    late = [run for run in failures if run < now.date() or now.hour >= 10]
    if late:
        raise SystemExit(f'Rodadas que faltam: {", ".join(str(run) for run in sorted(late))}')


if __name__ == '__main__':
    main()
