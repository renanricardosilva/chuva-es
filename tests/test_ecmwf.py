"""Testes da coleta das previsões do ECMWF, sem rede: os campos GRIB são montados aqui."""
import json
from concurrent.futures import ThreadPoolExecutor
from datetime import date, timedelta

import eccodes
import numpy as np
import pytest

from etl import coleta_ecmwf as ecmwf
from etl.nuvem import LocalStore

RUN = date(2026, 11, 15)


def make_field(run, period, value, unit_param):
    """Campo global de 0,25°, com o mesmo valor em toda parte, menos num ponto do ES."""
    handle = eccodes.codes_grib_new_from_samples('regular_ll_sfc_grib2')
    settings = {'Ni': 1440, 'Nj': 721, 'latitudeOfFirstGridPointInDegrees': 90, 'latitudeOfLastGridPointInDegrees': -90,
                'longitudeOfFirstGridPointInDegrees': 180, 'longitudeOfLastGridPointInDegrees': 179.75,
                'iDirectionIncrementInDegrees': 0.25, 'jDirectionIncrementInDegrees': 0.25,
                'dataDate': int(f'{run:%Y%m%d}'), 'dataTime': 0, 'paramId': unit_param, 'stepRange': period,
                'bitsPerValue': 24}
    for key, setting in settings.items():
        eccodes.codes_set(handle, key, setting)
    values = np.full((721, 1440), float(value))
    values[int((90 + 20.25) / 0.25), int((360 - 40.25 - 180) / 0.25)] = value * 2  # 20,25°S 40,25°O
    eccodes.codes_set_values(handle, values.ravel())
    content = eccodes.codes_get_message(handle)
    eccodes.codes_release(handle)
    return content


class FakeMirror:
    """Cópia de mentira. Chove 10 mm por dia; as probabilidades caem com o limite."""

    def __init__(self, runs, broken=None):
        self.runs, self.broken, self.files = runs, broken, {}

    def _build(self, path):
        run = date(int(path[:4]), int(path[4:6]), int(path[6:8]))
        if run not in self.runs or (self.broken and self.broken in path):
            raise ecmwf.NotPublished(path)
        fields = {}
        if 'oper' in path:
            step = int(path.split('000000-')[1].split('h-')[0])
            fields['tp', str(step)] = make_field(run, f'0-{step}', 0.010 * step / 24, 228)  # em metros
        else:
            for start in ecmwf.STEPS[:-1]:
                if (start + 24 <= 240) == ('240h' in path):
                    for limit, param in zip(ecmwf.THRESHOLDS, (131060, 131061, 131062, 131063, 131099), strict=True):
                        fields[f'tpg{limit}', f'{start}-{start + 24}'] = make_field(
                            run, f'{start}-{start + 24}', 40 / limit, param)
        content, index = b'', []
        for (param, step), field in fields.items():
            index.append(json.dumps({'type': 'fc' if param == 'tp' else 'ep', 'levtype': 'sfc', 'param': param, 'step': step,
                                     '_offset': len(content), '_length': len(field)}))
            content += field
        # Um membro do conjunto com o mesmo nome não pode ser confundido com o campo pedido
        index.append(json.dumps({'type': 'pf', 'levtype': 'sfc', 'param': 'tp', 'step': '12', 'number': '7',
                                 '_offset': 0, '_length': 1}))
        return content, '\n'.join(index).encode()

    def size(self, path):
        self.get(path, 0, 1)
        return len(self.files[path.rsplit('.', 1)[0]][0])

    def get(self, path, start=None, length=None):
        base = path.rsplit('.', 1)[0]
        if base not in self.files:
            self.files[base] = self._build(path)
        content, index = self.files[base]
        return index if path.endswith('.index') else content[start:start + length]


@pytest.fixture(scope='module')
def forecast():
    with ThreadPoolExecutor(1) as pool:
        return ecmwf.fetch_model(FakeMirror([RUN]), pool, RUN, 'IFS')


def test_uma_linha_por_dia_e_ponto(forecast):
    assert len(forecast) == ecmwf.DAYS * ecmwf.ES_POINTS
    assert not forecast.duplicated(['data', 'latitude', 'longitude']).any()
    assert forecast['data'].min() == RUN + timedelta(days=1)
    assert forecast['data'].max() == RUN + timedelta(days=14)
    assert (forecast['latitude'].min(), forecast['latitude'].max()) == (-21.5, -17.75)
    assert (forecast['longitude'].min(), forecast['longitude'].max()) == (-42.0, -39.5)


def test_chuva_do_dia_em_mm_e_no_ponto_certo(forecast):
    point = (forecast['latitude'] == -20.25) & (forecast['longitude'] == -40.25)
    assert forecast.loc[~point, 'chuva_mm'].to_numpy() == pytest.approx(10, abs=0.01)
    assert forecast.loc[point, 'chuva_mm'].to_numpy() == pytest.approx(20, abs=0.01)
    assert forecast.loc[~point, 'prob_10mm'].to_numpy() == pytest.approx(4, abs=0.05)


def test_chuva_acumulada_que_diminui_e_recusada():
    accumulated = {step: np.array([float(step)]) for step in ecmwf.STEPS}
    assert ecmwf.daily_rain(accumulated).ravel().tolist() == [24.0] * 14
    accumulated[36] = accumulated[12] - 0.01  # arredondamento do arquivo: vira zero
    assert ecmwf.daily_rain(accumulated)[0, 0] == 0
    accumulated[36] = accumulated[12] - 5
    with pytest.raises(ValueError, match='diminui'):
        ecmwf.daily_rain(accumulated)


def test_campo_trocado_ou_cortado_e_recusado():
    field = make_field(RUN, '0-36', 0.01, 228)
    with pytest.raises(ValueError, match='o campo recebido é de'):
        ecmwf.read_field(field, RUN + timedelta(days=1), 'tp', '0-36')
    with pytest.raises(ValueError, match='inteiro'):
        ecmwf.read_field(field[:-10], RUN, 'tp', '0-36')
    with pytest.raises(ValueError, match='o campo recebido é de'):
        ecmwf.read_field(field, RUN, 'tpg10', '0-36')


def test_coleta_retoma_so_o_que_falta(tmp_path):
    store, last = LocalStore(tmp_path), RUN + timedelta(days=1)
    failures = ecmwf.collect(store, None, FakeMirror([RUN]), RUN, last, workers=1)
    assert list(failures) == [last]
    assert ecmwf.known_runs(store.read(ecmwf.MANIFEST)) == {RUN}

    mirror = FakeMirror([RUN, last])
    assert ecmwf.collect(store, None, mirror, RUN, last, workers=1) == {}
    assert not any(path.startswith('20261115') for path in mirror.files)  # a primeira não é baixada de novo
    saved = store.read(ecmwf.month_path(2026, 11))
    assert len(saved) == 2 * len(ecmwf.MODELS) * ecmwf.DAYS * ecmwf.ES_POINTS


def test_rodada_incompleta_nao_entra(tmp_path):
    store = LocalStore(tmp_path)
    failures = ecmwf.collect(store, None, FakeMirror([RUN], broken='aifs-ens'), RUN, RUN, workers=1)
    assert RUN in failures and store.read(ecmwf.MANIFEST) is None


class FakeSession:
    """Responde conforme a cópia: {trecho do endereço: (código, conteúdo)}."""

    def __init__(self, answers):
        self.answers, self.headers, self.calls = answers, {}, []

    def get(self, url, headers, timeout):
        name = 'google' if 'googleapis' in url else 'aws'
        self.calls.append(name)
        response = ecmwf.requests.Response()
        response.status_code, response._content = self.answers[name]
        return response


def mirror_with(answers):
    mirror = ecmwf.Mirror(attempts=4, wait=0)
    mirror.local.session = FakeSession(answers)
    return mirror


def test_troca_de_copia_quando_uma_recusa_ou_nao_tem():
    for code in (503, 404):
        mirror = mirror_with({'google': (code, b''), 'aws': (200, b'indice')})
        assert mirror.get('x.index') == b'indice'
        assert mirror.local.session.calls == ['google', 'aws']


def test_so_desiste_como_nao_publicado_se_faltar_nas_duas():
    with pytest.raises(ecmwf.NotPublished):
        mirror_with({'google': (404, b''), 'aws': (404, b'')}).get('x.index')
    with pytest.raises(RuntimeError, match='sem resposta'):
        mirror_with({'google': (404, b''), 'aws': (503, b'')}).get('x.index')


def test_trecho_de_tamanho_errado_nao_passa():
    with pytest.raises(RuntimeError, match='tamanho pedido'):
        mirror_with({'google': (206, b'abc'), 'aws': (206, b'abc')}).get('x.grib2', 0, 10)


def index_of(*items):
    return '\n'.join(json.dumps({'levtype': 'sfc', 'param': param, 'step': '12-36', 'type': kind,
                                 '_offset': offset, '_length': length})
                     for kind, param, offset, length in items).encode()


def test_indice_com_blocos_emendados():
    def message(length):
        return b'GRIB' + bytes(4) + length.to_bytes(8) + bytes(length - 16)
    blocks = {'em': [('2t', 60)], 'es': [('2t', 40)], 'ep': [('tpg1', 20), ('tpg5', 30)]}

    def build(order):  # o índice de cada bloco começa do zero, em qualquer ordem no arquivo
        content, items = b'', []
        for kind in order:
            offset = 0
            for param, length in blocks[kind]:
                items.append((kind, param, offset, length))
                content, offset = content + message(length), offset + length
        return content, index_of(*items)

    for order in (('em', 'es', 'ep'), ('em', 'ep', 'es'), ('ep', 'em', 'es')):
        content, index = build(order)
        start, length = ecmwf.parse_index(index, len(content), lambda s, n: content[s:s + n])['tpg5', '12-36']
        assert content[start:start + length] == message(30), order

    right = index_of(('em', '2t', 0, 100), ('ep', 'tpg1', 100, 20), ('ep', 'tpg5', 120, 30))
    assert ecmwf.parse_index(right, 150, None)['tpg5', '12-36'] == (120, 30)
    with pytest.raises(ValueError, match='não corresponde'):
        ecmwf.parse_index(right, 999, None)
