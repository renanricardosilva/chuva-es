"""Leitura dos arquivos diários do MERGE (CPTEC/INPE) e das listas de arquivos do servidor.

O MERGE combina satélite e pluviômetros numa grade de 0,1° da América do Sul (ADR 0010).
Cada arquivo GRIB2 tem duas mensagens: a chuva do dia (mm) e o número de estações por célula.
O dia D vai das 13h UTC da véspera às 12h UTC de D.
"""
import re
from datetime import date, datetime, timezone

import eccodes
import numpy as np
import pandas as pd

BASE_URL = 'https://ftp.cptec.inpe.br/modelos/tempo/MERGE/GPM/DAILY'
PACKAGE_URL = f'{BASE_URL}/MERGE_NEW_1998_2024.tar.gz'
FIRST_DAY = date(1998, 1, 2)  # o dia 1º precisaria das horas de 31/12/1997

# Mensagens do arquivo: (disciplina, categoria, número) → coluna. O número de estações vem com um
# código de outra variável (pressão), por isso o nome que o leitor de GRIB mostra é ignorado.
MESSAGES = {(0, 15, 5): 'chuva_mm', (0, 3, 1): 'estacoes'}

STEP = 0.1
ORIGIN_LAT, ORIGIN_LON, GRID_COLUMNS = -60.05, -120.05, 1001  # grade completa do MERGE

# Centros das células que cobrem o ES continental, com uma célula de folga em volta.
# As ilhas oceânicas (Trindade e Martim Vaz) ficam de fora.
ES_LAT = (-21.45, -17.75)
ES_LON = (-41.95, -39.55)
ES_CELLS = 38 * 25

COLUMNS = ['data', 'id_celula', 'latitude', 'longitude', 'chuva_mm', 'estacoes']

LISTING_ROW = re.compile(
    r'href="MERGE_CPTEC_(\d{8})\.grib2".*?(\d{4}-\d{2}-\d{2} \d{2}:\d{2})\s*<', re.DOTALL)


def month_url(year, month):
    return f'{BASE_URL}/{year}/{month:02d}'


def file_name(day):
    return f'MERGE_CPTEC_{day:%Y%m%d}.grib2'


def parse_day(name):
    """Data no nome do arquivo, ou None se não for um arquivo diário do MERGE."""
    match = re.search(r'MERGE_CPTEC_(\d{8})\.grib2$', name)
    return datetime.strptime(match.group(1), '%Y%m%d').date() if match else None


def parse_listing(html):
    """Lista de uma pasta do servidor → {dia: data de modificação em UTC, com precisão de minuto}."""
    return {
        datetime.strptime(day, '%Y%m%d').date():
            datetime.strptime(modified, '%Y-%m-%d %H:%M').replace(tzinfo=timezone.utc)
        for day, modified in LISTING_ROW.findall(html)
    }


def _split_messages(content):
    """Separa as mensagens GRIB de um arquivo e devolve as alças do leitor, uma por vez."""
    position = 0
    while position < len(content):
        handle = eccodes.codes_new_from_message(content[position:])
        try:
            yield handle
            position += eccodes.codes_get(handle, 'totalLength')
        finally:
            eccodes.codes_release(handle)


def _axis(handle, prefix, size, positive):
    first = eccodes.codes_get(handle, f'{prefix}OfFirstGridPointInDegrees')
    return first + STEP * np.arange(size) * (1 if positive else -1)


def read_day(content, day):
    """Lê o conteúdo de um arquivo diário e devolve só as células do ES, uma linha por célula.

    Interrompe com erro se o arquivo não for o que se espera: um formato novo não pode virar dado.
    """
    fields = {}
    for handle in _split_messages(content):
        def get(key, handle=handle):
            return eccodes.codes_get(handle, key)

        code = (get('discipline'), get('parameterCategory'), get('parameterNumber'))
        if code not in MESSAGES or MESSAGES[code] in fields:
            raise ValueError(f'{day}: mensagem inesperada no arquivo, código {code}')
        if (get('dataDate'), get('dataTime')) != (int(f'{day:%Y%m%d}'), 1200):
            raise ValueError(f'{day}: o arquivo diz ser de {get("dataDate")}, {get("dataTime")} UTC')
        if abs(get('iDirectionIncrementInDegrees') - STEP) > 1e-6:
            raise ValueError(f'{day}: a grade não é mais de {STEP}°')

        rows, columns = get('Nj'), get('Ni')
        values = eccodes.codes_get_values(handle).reshape(rows, columns)
        values = np.where(values == get('missingValue'), np.nan, values)
        lat = _axis(handle, 'latitude', rows, get('jScansPositively') == 1)
        lon = _axis(handle, 'longitude', columns, True)
        lon = np.where(lon > 180, lon - 360, lon)
        in_lat = (lat > ES_LAT[0] - STEP / 2) & (lat < ES_LAT[1] + STEP / 2)
        in_lon = (lon > ES_LON[0] - STEP / 2) & (lon < ES_LON[1] + STEP / 2)
        fields[MESSAGES[code]] = (values[np.ix_(in_lat, in_lon)], lat[in_lat], lon[in_lon])

    if set(fields) != set(MESSAGES.values()):
        raise ValueError(f'{day}: faltam mensagens no arquivo, só vieram {sorted(fields)}')

    rain, lat, lon = fields['chuva_mm']
    stations = np.nan_to_num(fields['estacoes'][0], nan=0)  # célula sem estação vem como ausente
    if rain.size != ES_CELLS or stations.shape != rain.shape:
        raise ValueError(f'{day}: o recorte do ES tem {rain.size} células, e não {ES_CELLS}')
    if np.isnan(rain).any() or rain.min() < 0:
        raise ValueError(f'{day}: chuva ausente ou negativa no recorte do ES')

    grid_lat, grid_lon = (axis.ravel() for axis in np.meshgrid(lat, lon, indexing='ij'))
    row = np.rint((grid_lat - ORIGIN_LAT) / STEP).astype('int32')
    column = np.rint((grid_lon - ORIGIN_LON) / STEP).astype('int32')
    return pd.DataFrame({
        'data': day,
        'id_celula': row * GRID_COLUMNS + column,  # posição da célula na grade completa
        'latitude': grid_lat.round(2),
        'longitude': grid_lon.round(2),
        'chuva_mm': rain.ravel(),
        'estacoes': stations.ravel().astype('int16'),
    }, columns=COLUMNS).sort_values('id_celula', ignore_index=True)


def compare_days(before, after):
    """Diz o que mudou entre duas versões do mesmo dia: células alteradas e maior diferença (mm)."""
    merged = before.merge(after, on='id_celula', suffixes=('_antes', '_depois'), validate='one_to_one')
    if len(merged) != len(after):
        raise ValueError('as duas versões do dia não têm as mesmas células')
    difference = (merged['chuva_mm_depois'] - merged['chuva_mm_antes']).abs()
    return int((difference > 0).sum()), float(difference.max())
