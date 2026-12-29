"""Pesos das células do MERGE em cada município do ES, pela área de sobreposição (ADR 0010).

    python -m etl.pesos_municipios

A chuva de um município é a média das células que o tocam, e cada célula pesa conforme a parte do
município que ela cobre. O resultado fica em data/reference/pesos_merge_municipio.csv, versionado:
só muda se a malha do IBGE ou a grade do MERGE mudar.
"""
from pathlib import Path

import geopandas as gpd
import numpy as np
import pandas as pd
from shapely.geometry import box

MALHA = Path('data/raw/ibge/ES_Municipios_2025.shp')
REGIONS = Path('data/reference/regionalizacao_es.csv')
OUTPUT = Path('data/reference/pesos_merge_municipio.csv')

# Grade do MERGE: centros a cada 0,1°, com a mesma numeração de etl/merge_inpe.py
STEP, ORIGIN_LAT, ORIGIN_LON, GRID_COLUMNS = 0.1, -60.05, -120.05, 1001
# Projeção de Albers para o Brasil (IBGE), que preserva as áreas
EQUAL_AREA = ('+proj=aea +lat_1=-2 +lat_2=-22 +lat_0=-12 +lon_0=-54 +x_0=5000000 +y_0=10000000 '
              '+ellps=GRS80 +units=m +no_defs')
OCEANIC_ISLANDS_LON = -39  # a leste daqui ficam só Trindade e Martim Vaz (município de Vitória)


def read_municipalities(path=MALHA):
    """Municípios em graus, sem as ilhas oceânicas."""
    malha = gpd.read_file(path)[['CD_MUN', 'NM_MUN', 'geometry']]
    parts = malha.explode(index_parts=False)
    continental = parts[parts.bounds['minx'] < OCEANIC_ISLANDS_LON]
    return continental.dissolve(by='CD_MUN', as_index=False)


def build_cells(bounds, crs):
    """Células do MERGE que cobrem a área dada (oeste, sul, leste, norte)."""
    west, south, east, north = bounds
    rows = range(round((south - ORIGIN_LAT) / STEP) - 1, round((north - ORIGIN_LAT) / STEP) + 2)
    columns = range(round((west - ORIGIN_LON) / STEP) - 1, round((east - ORIGIN_LON) / STEP) + 2)
    records = []
    for row in rows:
        for column in columns:
            lat, lon = ORIGIN_LAT + row * STEP, ORIGIN_LON + column * STEP
            records.append({
                'id_celula': row * GRID_COLUMNS + column,
                'latitude': round(lat, 2), 'longitude': round(lon, 2),
                'geometry': box(lon - STEP / 2, lat - STEP / 2, lon + STEP / 2, lat + STEP / 2)})
    return gpd.GeoDataFrame(records, crs=crs)


def compute_weights(municipalities, cells):
    """Uma linha por par município-célula, com a área comum (km²) e o peso no município."""
    pieces = gpd.overlay(municipalities, cells, how='intersection', keep_geom_type=True)
    pieces['area_km2'] = pieces.to_crs(EQUAL_AREA).area / 1e6
    pieces['peso'] = pieces['area_km2'] / pieces.groupby('CD_MUN')['area_km2'].transform('sum')
    return pieces


def main():
    regions = pd.read_csv(REGIONS, dtype={'cd_municipio': str})
    municipalities = read_municipalities()
    if set(municipalities['CD_MUN']) != set(regions['cd_municipio']):
        raise SystemExit('A malha e a regionalização não têm os mesmos municípios.')

    cells = build_cells(municipalities.total_bounds, municipalities.crs)
    weights = compute_weights(municipalities, cells)
    result = (weights.rename(columns={'CD_MUN': 'cd_municipio'})
              [['cd_municipio', 'id_celula', 'latitude', 'longitude', 'area_km2', 'peso']]
              .sort_values(['cd_municipio', 'id_celula'])
              .round({'area_km2': 4, 'peso': 8}))
    total = result.groupby('cd_municipio')['peso'].sum()
    if not np.allclose(total, 1, atol=1e-6):
        raise SystemExit('Há município cujos pesos não somam 1.')
    result.to_csv(OUTPUT, index=False, lineterminator='\n')
    print(f'{result["cd_municipio"].nunique()} municípios, {result["id_celula"].nunique()} células, '
          f'{len(result)} pares, {result["area_km2"].sum():,.1f} km²')


if __name__ == '__main__':
    main()
