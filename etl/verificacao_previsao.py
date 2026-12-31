"""Compara a chuva prevista pelo ECMWF com a observada na grade do MERGE (#155).

A pergunta é se a previsão erra menos que uma referência simples: responder todo dia a chuva média do período.
O erro é o quadrático, que pesa mais os grandes enganos, e sai em % do erro da referência: abaixo de 100, a previsão
ajudou; acima, a média teria servido melhor. O intervalo de 95% vem de sorteios de semanas inteiras, porque dias
vizinhos se parecem e não valem como casos independentes.
"""
import numpy as np
import pandas as pd

RAINY_MM = 1       # dia com chuva, a mesma regra do resto do projeto (ADR 0008)
BLOCK_DAYS = 7     # tamanho dos blocos sorteados e distância mínima entre o dia corrigido e os usados na correção
DRAWS = 4000
KEYS = ['nivel', 'modelo', 'prazo_dias']


def select_period(frame, start, end):
    """Os mesmos dias para todos os prazos, modelos e territórios; falha se faltar algum."""
    period = frame[frame['data'].between(start, end)].copy()
    expected = len(pd.date_range(start, end))
    days = period.groupby([*KEYS, 'regiao'])['data'].agg(['nunique', 'size'])
    if not days.eq(expected).all().all():
        raise ValueError('Há prazo, modelo ou território com dias faltando ou repetidos no período')
    return period


def by_day(frame, values):
    """Média dos territórios em cada dia."""
    return values.groupby(frame['data']).mean().to_numpy()


def without_nearby(table, gap=BLOCK_DAYS):
    """Para cada dia, a soma dos dias a mais de `gap` dias de distância: nenhum dia ajuda a corrigir a si mesmo."""
    values = table.to_numpy(dtype=float)
    position = np.arange(len(values))
    return np.array([values[np.abs(position - i) > gap].sum(axis=0) for i in position])


def compare_one(frame, draws, rescale):
    wide = frame.pivot(index='data', columns='regiao', values=['previsto_mm', 'observado_mm'])
    forecast, observed = wide['previsto_mm'], wide['observado_mm']
    if rescale:
        # O exagero médio e a média de referência saem dos outros dias, sem os vizinhos
        factor = without_nearby(observed.sum(axis=1)) / without_nearby(forecast.sum(axis=1))
        forecast = forecast.mul(factor, axis=0)
        reference = without_nearby(observed) / without_nearby(observed.notna())
    else:
        reference = np.broadcast_to(observed.mean().to_numpy(), observed.shape)
    error = ((forecast - observed) ** 2).mean(axis=1).to_numpy()
    error_reference = ((observed - reference) ** 2).mean(axis=1).to_numpy()
    sampled = 100 * error[draws].mean(axis=1) / error_reference[draws].mean(axis=1)
    low, high = np.percentile(sampled, [2.5, 97.5])
    rain, rain_forecast = observed.ge(RAINY_MM).to_numpy(), forecast.ge(RAINY_MM).to_numpy()
    return pd.Series({
        'erro_relativo': 100 * error.mean() / error_reference.mean(), 'minimo': low, 'maximo': high,
        'erro_medio_mm': (forecast - observed).abs().to_numpy().mean(),
        'exagero': 100 * (forecast.to_numpy().sum() / observed.to_numpy().sum() - 1),
        'acerto_dia_com_chuva': 100 * (rain == rain_forecast).mean(),
    })


def block_draws(n_days, block=BLOCK_DAYS, draws=DRAWS, seed=2026):
    """Posições dos dias em cada sorteio, em blocos seguidos."""
    starts = np.random.default_rng(seed).integers(0, n_days - block + 1, (draws, -(-n_days // block)))
    return (starts[:, :, None] + np.arange(block)).reshape(draws, -1)[:, :n_days]


def compare(frame, rescale=False):
    """Uma linha por nível, modelo e prazo. `frame` vem de select_period()."""
    draws = block_draws(frame['data'].nunique())
    rows = {key: compare_one(group, draws, rescale) for key, group in frame.groupby(KEYS)}
    return pd.DataFrame(rows).T.rename_axis(KEYS)


def model_difference(frame, first='IFS', second='AIFS'):
    """Erro médio em mm do primeiro modelo menos o do segundo, nos mesmos dias, com o intervalo de 95%."""
    draws = block_draws(frame['data'].nunique())
    rows = {}
    for key, group in frame.groupby(['nivel', 'prazo_dias']):
        error = {m: by_day(g, (g['previsto_mm'] - g['observado_mm']).abs()) for m, g in group.groupby('modelo')}
        gap = error[first] - error[second]
        rows[key] = dict(zip(['diferenca_mm', 'minimo', 'maximo'],
                             [gap.mean(), *np.percentile(gap[draws].mean(axis=1), [2.5, 97.5])]))
    return pd.DataFrame(rows).T.rename_axis(['nivel', 'prazo_dias'])
