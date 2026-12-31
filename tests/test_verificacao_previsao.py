"""Testes da comparação entre a chuva prevista e a observada (#155)."""
import numpy as np
import pandas as pd
import pytest

from etl.verificacao_previsao import (
    block_draws,
    compare,
    model_difference,
    select_period,
)

DAYS = pd.date_range('2026-10-01', periods=60)
RAIN = np.random.default_rng(1).gamma(0.5, 8, len(DAYS))


def forecasts(values, model='IFS'):
    return pd.DataFrame({'nivel': 'estado', 'regiao': 'Teste', 'modelo': model, 'prazo_dias': 1, 'data': DAYS,
                         'previsto_mm': values, 'observado_mm': RAIN})


def test_previsao_perfeita_nao_tem_erro():
    result = compare(forecasts(RAIN)).iloc[0]
    assert result['erro_relativo'] == 0
    assert result['acerto_dia_com_chuva'] == 100


def test_prever_sempre_a_media_empata_com_a_referencia():
    result = compare(forecasts(RAIN.mean())).iloc[0]
    assert result[['erro_relativo', 'minimo', 'maximo']].tolist() == pytest.approx([100, 100, 100])


def test_exagero_constante_some_na_correcao():
    doubled = forecasts(RAIN * 2)
    assert compare(doubled).iloc[0]['exagero'] == pytest.approx(100)
    assert compare(doubled, rescale=True).iloc[0]['erro_relativo'] == pytest.approx(0, abs=1e-9)


def test_diferenca_entre_modelos_tem_o_sinal_do_pior():
    both = pd.concat([forecasts(RAIN + 2, 'IFS'), forecasts(RAIN + 0.5, 'AIFS')])
    assert model_difference(both).iloc[0].tolist() == pytest.approx([1.5, 1.5, 1.5])


def test_dia_faltando_impede_a_comparacao():
    with pytest.raises(ValueError):
        select_period(forecasts(RAIN).drop(index=10), DAYS[0], DAYS[-1])


def test_sorteio_mantem_os_dias_em_sequencia():
    draws = block_draws(20, block=7, draws=50)
    assert draws.shape == (50, 20)
    assert (np.diff(draws[:, :7]) == 1).all()
