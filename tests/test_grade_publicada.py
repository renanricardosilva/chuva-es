"""Testes dos arquivos públicos da chuva em grade (#150)."""
import pandas as pd
import pytest

from etl.grade_publicada import TERRITORIES, check, prepare, read_table, write_table

NAME = 'grade_chuva_diaria_regiao'


@pytest.fixture
def daily():
    rows = [
        {'data': day, 'nivel': level, 'regiao': f'{level} {n:02d}', 'id_municipio': 3200000 + n if level == 'município' else None,
         'chuva_mm': n + 0.12345, 'fracao_com_pluviometro': 1 / 3}
        for day in ('2026-12-28', '2026-12-29') for level, total in TERRITORIES.items() for n in range(total)
    ]
    return prepare(NAME, pd.DataFrame(rows))


def test_ida_e_volta_preserva_tudo(daily, tmp_path):
    write_table(NAME, daily, tmp_path)
    pd.testing.assert_frame_equal(read_table(NAME, tmp_path), daily)


def test_numeros_com_tres_casas_e_codigo_inteiro(daily):
    assert daily['fracao_com_pluviometro'].unique().tolist() == [0.333]
    assert daily.loc[daily['nivel'] == 'estado', 'id_municipio'].isna().all()
    assert str(daily['id_municipio'].dtype) == 'Int64'


@pytest.mark.parametrize('damage, message', [
    (lambda f: f.iloc[:0], 'sem linhas'),
    (lambda f: f.iloc[1:], 'território faltando'),
    (lambda f: pd.concat([f, f.iloc[:1]]), 'chave repetida'),
    (lambda f: f.assign(chuva_mm=-1.0), 'chuva negativa'),
    (lambda f: f.assign(chuva_mm=None), 'nula'),
])
def test_tabela_com_problema_e_recusada(daily, damage, message):
    with pytest.raises(ValueError, match=message):
        check(NAME, damage(daily))
