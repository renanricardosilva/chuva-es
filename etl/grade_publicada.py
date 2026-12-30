"""As tabelas públicas da chuva em grade: o que têm, como se chamam os arquivos e como são conferidas (ADR 0010).

Usado por quem publica (etl/publicar_grade.py) e por quem carrega no PostgreSQL (etl/load_grid.py).
"""
import pandas as pd

RELEASE = 'dados-grade'
BASE_URL = f'https://github.com/renanricardosilva/chuva-es/releases/download/{RELEASE}'

# A série diária passa de 900 mil linhas: vai compactada. `decimais` arredonda o que o cálculo deixa sobrando.
TABLES = {
    'grade_chuva_diaria_regiao': {
        'arquivo': 'grade_chuva_diaria_regiao.zip',
        'colunas': ['data', 'nivel', 'regiao', 'id_municipio', 'chuva_mm', 'fracao_com_pluviometro'],
        'chave': ['data', 'nivel', 'regiao'],
        'valor': 'chuva_mm',
        'periodo': 'data',
    },
    'grade_climatologia_mensal_regiao': {
        'arquivo': 'grade_climatologia_mensal_regiao.csv',
        'colunas': ['nivel', 'regiao', 'id_municipio', 'mes_do_ano', 'chuva_media_mm', 'desvio_padrao_mm',
                    'n_anos', 'ano_inicio', 'ano_fim', 'dias_com_chuva_medio'],
        'chave': ['nivel', 'regiao', 'mes_do_ano'],
        'valor': 'chuva_media_mm',
        'periodo': None,
    },
    'grade_anomalia_mensal_regiao': {
        'arquivo': 'grade_anomalia_mensal_regiao.csv',
        'colunas': ['nivel', 'regiao', 'id_municipio', 'mes', 'ano', 'mes_do_ano', 'chuva_mm', 'climatologia_mm',
                    'anomalia_mm', 'razao', 'n_dias', 'dias_do_mes', 'mes_fechado', 'fracao_com_pluviometro',
                    'dias_com_chuva', 'dias_com_chuva_normal', 'maior_chuva_dia_mm'],
        'chave': ['nivel', 'regiao', 'mes'],
        'valor': 'chuva_mm',
        'periodo': 'mes',
    },
}
DECIMALS = 3
INTEGERS = ['id_municipio', 'mes_do_ano', 'n_anos', 'ano_inicio', 'ano_fim', 'ano', 'n_dias', 'dias_do_mes']
TERRITORIES = {'município': 78, 'microrregião': 10, 'macrorregião': 4, 'estado': 1}


def prepare(name, frame):
    """Colunas na ordem do contrato, linhas na ordem da chave e números com 3 casas."""
    spec = TABLES[name]
    frame = frame[spec['colunas']].copy()
    for column in frame.columns.intersection(INTEGERS):
        frame[column] = frame[column].astype('Int64')  # aceita nulo: só município tem código do IBGE
    numbers = frame.columns[[pd.api.types.is_float_dtype(kind) for kind in frame.dtypes]]
    frame[numbers] = frame[numbers].astype('float64').round(DECIMALS)
    if spec['periodo']:
        frame[spec['periodo']] = pd.to_datetime(frame[spec['periodo']]).dt.date
    return frame.sort_values(spec['chave'], ignore_index=True)


def check(name, frame):
    """Recusa uma tabela vazia, com chave repetida ou nula, chuva negativa ou território faltando."""
    spec = TABLES[name]
    problems = []
    if frame.empty:
        problems.append('sem linhas')
    if frame.duplicated(spec['chave']).any():
        problems.append('chave repetida')
    if frame[[*spec['chave'], spec['valor']]].isna().any().any():
        problems.append('chave ou chuva nula')
    if (frame[spec['valor']] < 0).any():
        problems.append('chuva negativa')
    period = next(column for column in spec['chave'] if column not in ('nivel', 'regiao'))
    counts = frame.groupby([period, 'nivel']).size().unstack(fill_value=0)
    if not (counts.reindex(columns=TERRITORIES, fill_value=0) == pd.Series(TERRITORIES)).all().all():
        problems.append('território faltando')
    if problems:
        raise ValueError(f'{name}: {", ".join(problems)}')
    return frame


def write_table(name, frame, folder):
    """Grava o CSV da tabela (UTF-8, vírgula, ponto decimal) e devolve o caminho."""
    path = folder / TABLES[name]['arquivo']
    options = {'method': 'zip', 'archive_name': f'{name}.csv'} if path.suffix == '.zip' else None
    frame.to_csv(path, index=False, compression=options, encoding='utf-8')
    return path


def read_table(name, folder):
    """Lê o arquivo publicado, com os tipos do contrato."""
    spec = TABLES[name]
    frame = pd.read_csv(folder / spec['arquivo'], encoding='utf-8')
    missing = set(spec['colunas']) - set(frame.columns)
    if missing:
        raise ValueError(f'{name}: faltam as colunas {sorted(missing)}')
    return prepare(name, frame)
