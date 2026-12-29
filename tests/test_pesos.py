"""Testes dos pesos das células do MERGE nos municípios (só leem os arquivos versionados)."""
from datetime import date
from pathlib import Path

import pandas as pd
import pytest

from etl.merge_inpe import read_day

ROOT = Path(__file__).parent.parent
WEIGHTS = pd.read_csv(ROOT / 'data/reference/pesos_merge_municipio.csv', dtype={'cd_municipio': str})
REGIONS = pd.read_csv(ROOT / 'data/reference/regionalizacao_es.csv', dtype={'cd_municipio': str})


def test_os_78_municipios_com_pesos_que_somam_1():
    total = WEIGHTS.groupby('cd_municipio')['peso'].sum()
    assert set(total.index) == set(REGIONS['cd_municipio']) and len(total) == 78
    assert total.to_numpy() == pytest.approx(1, abs=1e-6)
    assert not WEIGHTS.duplicated(['cd_municipio', 'id_celula']).any()
    assert (WEIGHTS['peso'] > 0).all()


def test_area_do_estado_sem_as_ilhas_oceanicas():
    # IBGE, malha de 2025: 46.074,4 km². Trindade e Martim Vaz (10,7 km²) ficam de fora.
    assert WEIGHTS['area_km2'].sum() == pytest.approx(46074.44 - 10.67, abs=0.5)
    assert WEIGHTS['longitude'].max() < -39


def test_as_celulas_existem_no_recorte_do_merge():
    day = date(2026, 11, 15)
    grid = read_day((ROOT / 'tests/dados/MERGE_CPTEC_20261115.grib2').read_bytes(), day)
    merged = WEIGHTS.merge(grid, on='id_celula', suffixes=('', '_merge'), validate='many_to_one')
    assert len(merged) == len(WEIGHTS)
    assert (merged['latitude'] == merged['latitude_merge']).all()
    assert (merged['longitude'] == merged['longitude_merge']).all()

    # Estado: média pela área (ADR 0010), e não a média das quatro macrorregiões (ADR 0005)
    assert (merged['chuva_mm'] * merged['area_km2']).sum() / merged['area_km2'].sum() == pytest.approx(2.87, abs=0.01)


def test_piuma_conferida_a_mao():
    # Chuva das três células em 18/12/2026, lida pelo PO no BigQuery em 29/12/2026
    rain = {393184: 15.875, 393185: 15.625, 394186: 11.5}
    piuma = WEIGHTS[WEIGHTS['cd_municipio'] == '3204203']
    assert set(piuma['id_celula']) == set(rain)
    assert (piuma['peso'] * piuma['id_celula'].map(rain)).sum() == pytest.approx(15.46, abs=0.005)
