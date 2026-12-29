"""Testes da leitura e da coleta do MERGE, sem rede e sem nuvem."""
import io
import tarfile
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

import eccodes
import pytest

from etl import coleta_merge as coleta
from etl.merge_inpe import ES_CELLS, compare_days, file_name, month_url, parse_listing, read_day
from etl.nuvem import LocalStore

DAY = date(2026, 11, 15)
SAMPLE = (Path(__file__).parent / 'dados' / file_name(DAY)).read_bytes()
FIRST = datetime(2026, 11, 16, 2, 38, tzinfo=timezone.utc)
LATER = datetime(2026, 11, 25, 20, 27, tzinfo=timezone.utc)


def listing_html(days):
    return ''.join(
        f'<tr><td><a href="{file_name(day)}">{file_name(day)}</a></td>'
        f'<td class="indexcollastmod">{modified:%Y-%m-%d %H:%M}  </td><td>453K</td></tr>\n'
        f'<tr><td><a href="{file_name(day)[:-6]}.idx">x</a></td><td>2026-01-01 00:00  </td></tr>\n'
        for day, modified in days.items())


class FakeInpe:
    """Servidor de mentira: {dia: (data de modificação, conteúdo)}."""

    def __init__(self, files):
        self.files, self.requests = files, []

    def listing(self, year, month):
        return parse_listing(listing_html({day: modified for day, (modified, _) in self.files.items()
                                           if (day.year, day.month) == (year, month)}))

    def get(self, url):
        self.requests.append(url)
        for day, (_, content) in self.files.items():
            if url == f'{month_url(day.year, day.month)}/{file_name(day)}':
                return content
        return None


@pytest.fixture
def store(tmp_path):
    return LocalStore(tmp_path)


def run(store, inpe, limit=100):
    return coleta.collect(store, None, inpe, [(2026, 11)], limit)


def test_recorte_do_es():
    frame = read_day(SAMPLE, DAY)
    assert len(frame) == ES_CELLS and frame['id_celula'].is_unique
    assert (frame['latitude'].min(), frame['latitude'].max()) == (-21.45, -17.75)
    assert (frame['longitude'].min(), frame['longitude'].max()) == (-41.95, -39.55)
    # Conferido no arquivo original: a célula mais chuvosa do dia e a sua estação
    top = frame.loc[frame['chuva_mm'].idxmax()]
    assert (top['latitude'], top['longitude'], top['chuva_mm'], top['estacoes']) == (-19.95, -41.05, 51.125, 1)
    # Célula sem estação vale 0, e não o código de ausente (9999)
    assert (frame['estacoes'] > 0).sum() == 140 and frame['estacoes'].sum() == 191


def test_arquivo_de_outro_dia_e_recusado():
    with pytest.raises(ValueError, match='diz ser de 20261115'):
        read_day(SAMPLE, date(2026, 11, 16))


def test_arquivo_incompleto_e_recusado():
    with pytest.raises(eccodes.CodesInternalError):
        read_day(SAMPLE[:-100], DAY)


def test_lista_do_servidor():
    days = {DAY: LATER, DAY + timedelta(days=1): FIRST}
    assert parse_listing(listing_html(days)) == days


def test_coleta_nova_e_repetida(store):
    inpe = FakeInpe({DAY: (FIRST, SAMPLE)})
    assert run(store, inpe) == []
    assert coleta.read_manifest(store)['situacao'].tolist() == ['novo']
    assert run(store, inpe) == []
    assert len(inpe.requests) == 1  # nada mudou: a segunda execução não baixa de novo
    assert len(coleta.read_manifest(store)) == 1


def test_arquivo_regravado_igual(store):
    run(store, FakeInpe({DAY: (FIRST, SAMPLE)}))
    run(store, FakeInpe({DAY: (LATER, SAMPLE)}))
    manifest = coleta.read_manifest(store)
    assert manifest['situacao'].tolist() == ['novo', 'regravado_igual']
    assert manifest['celulas_alteradas'].iloc[1] == 0
    assert len(store.read(coleta.month_path(2026, 11))) == ES_CELLS  # sem linha repetida


def test_arquivo_alterado_registra_o_que_mudou(store, monkeypatch):
    run(store, FakeInpe({DAY: (FIRST, SAMPLE)}))

    def wetter(content, day):  # a nova versão tem 2 mm a mais em uma célula
        frame = read_day(SAMPLE, day)
        frame.loc[10, 'chuva_mm'] += 2
        return frame
    monkeypatch.setattr(coleta, 'read_day', wetter)
    run(store, FakeInpe({DAY: (LATER, SAMPLE + b'x')}))

    last = coleta.read_manifest(store).iloc[-1]
    assert (last['situacao'], last['celulas_alteradas'], last['maior_diferenca_mm']) == ('alterado', 1, 2.0)
    saved = store.read(coleta.month_path(2026, 11))
    assert saved['chuva_mm'].sum() == pytest.approx(read_day(SAMPLE, DAY)['chuva_mm'].sum() + 2)


def test_dia_com_problema_nao_impede_os_outros_e_volta_na_proxima(store):
    bad = DAY + timedelta(days=1)
    errors = run(store, FakeInpe({DAY: (FIRST, SAMPLE), bad: (FIRST, SAMPLE)}))  # conteúdo do dia errado
    assert len(errors) == 1 and str(bad) in errors[0]
    assert coleta.read_manifest(store)['data'].tolist() == [DAY]
    known = coleta.last_versions(coleta.read_manifest(store))
    assert coleta.pending_days({DAY: FIRST, bad: FIRST}, known) == [bad]


def test_limite_de_arquivos(store):
    inpe = FakeInpe({DAY: (FIRST, SAMPLE), DAY + timedelta(days=1): (FIRST, SAMPLE)})
    run(store, inpe, limit=1)
    assert len(inpe.requests) == 1


def test_pacote_historico_e_o_que_mudou_depois_dele(store, monkeypatch):
    def fake_package(target):
        with tarfile.open(target, 'w:gz') as package:
            for name in (f'./2026/11/{file_name(DAY)}', './2026/11/MERGE_CPTEC_20261115.idx'):
                info = tarfile.TarInfo(name)
                info.size, info.mtime = len(SAMPLE), FIRST.timestamp() + 41  # o pacote guarda os segundos
                package.addfile(info, io.BytesIO(SAMPLE))
    inpe = FakeInpe({DAY: (FIRST, SAMPLE)})
    inpe.download_package = fake_package
    coleta.load_package(store, None, inpe)
    assert coleta.read_manifest(store)['origem'].tolist() == ['pacote']
    run(store, inpe)
    assert inpe.requests == []  # mesma versão no servidor, mesmo sem os segundos: não baixa
    with pytest.raises(SystemExit, match='primeira carga'):
        coleta.load_package(store, None, inpe)


def test_dias_faltando(store):
    run(store, FakeInpe({DAY: (FIRST, SAMPLE)}))
    manifest = coleta.read_manifest(store)
    later = manifest.assign(data=DAY + timedelta(days=3))
    both = coleta.pd.concat([manifest, later])
    assert coleta.missing_days(both) == [DAY + timedelta(days=1), DAY + timedelta(days=2)]


def test_meses_a_conferir():
    assert coleta.recent_months(date(2027, 1, 5), 2) == [(2026, 12), (2027, 1)]
    every = coleta.recent_months(date(2026, 12, 28), None)
    assert every[0] == (1998, 1) and len(every) == 348


def test_comparacao_exige_as_mesmas_celulas():
    frame = read_day(SAMPLE, DAY)
    with pytest.raises(ValueError, match='mesmas células'):
        compare_days(frame.iloc[1:], frame)
