"""Testes da regra dos zeros suspeitos (ADR 0006, #153)."""
import pandas as pd

from etl.zeros_suspeitos import find_stretches, mark_reviewed


def station(zeros=12, grid=(9, 8, 7), missing=()):
    """Um dia de chuva, `zeros` dias de zero com a chuva da grade nos primeiros deles, e outro dia de chuva."""
    rain = [5.0] + [0.0] * zeros + [5.0]
    grid = [5.0, *grid] + [0.0] * (zeros - len(grid)) + [5.0]
    frame = pd.DataFrame({'codigo': 'A000', 'municipio': 'Teste', 'data': pd.date_range('2026-05-01', periods=zeros + 2),
                          'estacao_mm': rain, 'grade_mm': grid})
    return frame.drop(index=list(missing)).reset_index(drop=True)


def test_zeros_longos_com_chuva_em_volta_sao_apontados():
    found = find_stretches(station())
    assert len(found) == 1
    assert (found.loc[0, 'inicio'], found.loc[0, 'fim']) == (pd.Timestamp('2026-05-02'), pd.Timestamp('2026-05-13'))
    assert (found.loc[0, 'dias_zero'], found.loc[0, 'grade_mm'], found.loc[0, 'grade_dias']) == (12, 24.0, 3)


def test_seca_de_verdade_nao_e_apontada():
    assert find_stretches(station(zeros=60, grid=(2, 2, 2))).empty


def test_sequencia_curta_e_temporal_isolado_nao_sao_apontados():
    assert find_stretches(station(zeros=9)).empty
    assert find_stretches(station(grid=(40,))).empty


def test_dia_sem_medicao_nao_quebra_a_sequencia():
    assert find_stretches(station(missing=[6])).loc[0, 'dias_zero'] == 11


def test_so_o_que_esta_inteiro_na_lista_conta_como_conferido():
    found = find_stretches(station())
    def listed(end):
        return pd.DataFrame({'codigo': ['A000'], 'inicio_utc': [pd.Timestamp('2026-05-01 13:00', tz='UTC')],
                             'fim_utc': [pd.Timestamp(end, tz='UTC')]})
    assert mark_reviewed(found, listed('2026-05-13 12:00'))['conferido'].tolist() == [True]
    assert mark_reviewed(found, listed('2026-05-10 12:00'))['conferido'].tolist() == [False]
