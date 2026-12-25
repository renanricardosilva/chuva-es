-- 01_criar_tabelas.sql
-- Cria as tabelas do banco ambiental_es, conforme a ADR 0003 (docs/modelo-dados.md).
-- Pode ser executado mais de uma vez: só cria o que ainda não existe.
-- O arquivo está em UTF-8; sem esta linha, o psql do Windows o leria como WIN1252
SET client_encoding = 'UTF8';

-- Fontes dos dados (INMET, IBGE, IJSN...)
CREATE TABLE IF NOT EXISTS dim_fonte (
    id_fonte  smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sigla     text NOT NULL UNIQUE,
    nome      text NOT NULL,
    url       text
);
COMMENT ON TABLE dim_fonte IS 'Instituições que fornecem os dados (ex.: INMET, IBGE).';

-- Variáveis medidas (precipitação, temperatura...)
CREATE TABLE IF NOT EXISTS dim_variavel (
    id_variavel  smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo       text NOT NULL UNIQUE,
    nome         text NOT NULL,
    unidade      text NOT NULL,
    agregacao    text NOT NULL CHECK (agregacao IN ('soma', 'media'))
);
COMMENT ON TABLE dim_variavel IS 'Variáveis medidas, com unidade e forma de agregação (soma ou média).';

-- Regionalização do ES: macrorregiões de planejamento
CREATE TABLE IF NOT EXISTS dim_macrorregiao (
    id_macrorregiao  smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nome             text NOT NULL UNIQUE
);
COMMENT ON TABLE dim_macrorregiao IS 'Macrorregiões de planejamento do Espírito Santo.';

-- Regionalização do ES: microrregiões, cada uma dentro de uma macrorregião
CREATE TABLE IF NOT EXISTS dim_microrregiao (
    id_microrregiao  smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nome             text NOT NULL UNIQUE,
    id_macrorregiao  smallint NOT NULL REFERENCES dim_macrorregiao (id_macrorregiao)
);
COMMENT ON TABLE dim_microrregiao IS 'Microrregiões de planejamento do Espírito Santo.';

-- Municípios do ES, com o limite territorial
CREATE TABLE IF NOT EXISTS dim_municipio (
    id_municipio     integer PRIMARY KEY,
    nome             text NOT NULL,
    id_microrregiao  smallint NOT NULL REFERENCES dim_microrregiao (id_microrregiao),
    geom             geometry(MultiPolygon, 4674) NOT NULL
);
COMMENT ON TABLE dim_municipio IS 'Municípios do ES; id_municipio é o código IBGE de 7 dígitos.';
CREATE INDEX IF NOT EXISTS idx_municipio_geom ON dim_municipio USING gist (geom);

-- Estações (pontos de monitoramento), de qualquer fonte
CREATE TABLE IF NOT EXISTS dim_estacao (
    id_estacao            integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo                text NOT NULL,
    nome                  text NOT NULL,
    id_fonte              smallint NOT NULL REFERENCES dim_fonte (id_fonte),
    id_municipio          integer REFERENCES dim_municipio (id_municipio),
    situacao              text,
    altitude_m            numeric(7, 2),
    data_inicio_operacao  date,
    geom                  geometry(Point, 4674) NOT NULL,
    UNIQUE (id_fonte, codigo)
);
COMMENT ON TABLE dim_estacao IS 'Pontos de monitoramento; o código é único dentro de cada fonte.';
CREATE INDEX IF NOT EXISTS idx_estacao_geom ON dim_estacao USING gist (geom);

-- Medições: uma linha por estação, variável e momento (formato longo)
CREATE TABLE IF NOT EXISTS f_medicao (
    id_estacao     integer     NOT NULL REFERENCES dim_estacao (id_estacao),
    id_variavel    smallint    NOT NULL REFERENCES dim_variavel (id_variavel),
    data_hora_utc  timestamptz NOT NULL,
    valor          numeric,
    PRIMARY KEY (id_estacao, id_variavel, data_hora_utc)
);
COMMENT ON TABLE f_medicao IS 'Medições horárias em UTC; valor nulo indica hora sem registro.';

-- Índices climáticos de grande escala (El Niño e La Niña, e no futuro outros), conforme a ADR 0008
CREATE TABLE IF NOT EXISTS dim_indice (
    id_indice  smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo     text NOT NULL UNIQUE,
    nome       text NOT NULL,
    unidade    text NOT NULL,
    descricao  text,
    id_fonte   smallint NOT NULL REFERENCES dim_fonte (id_fonte)
);
COMMENT ON TABLE dim_indice IS 'Índices climáticos de grande escala (ex.: RONI e ONI, do CPC/NOAA), conforme a ADR 0008.';

-- Valores dos índices: uma linha por índice e trimestre móvel
CREATE TABLE IF NOT EXISTS f_indice_climatico (
    id_indice    smallint     NOT NULL REFERENCES dim_indice (id_indice),
    mes_central  date         NOT NULL CHECK (extract(day FROM mes_central) = 1),
    trimestre    text         NOT NULL CHECK (trimestre IN ('DJF', 'JFM', 'FMA', 'MAM', 'AMJ', 'MJJ',
                                                            'JJA', 'JAS', 'ASO', 'SON', 'OND', 'NDJ')),
    valor        numeric(5, 2) NOT NULL,
    PRIMARY KEY (id_indice, mes_central)
);
COMMENT ON TABLE f_indice_climatico IS 'Valor de cada índice por trimestre móvel. mes_central é o mês do meio do trimestre, no ano usado pelo CPC: DJF 2016 (dez/2015 a fev/2016) = 2016-01-01; NDJ 2015 (nov/2015 a jan/2016) = 2015-12-01.';

-- Registro das cargas (o "CHANGELOG dos dados"): uma linha por arquivo carregado, no padrão do
-- ar.manifesto_ingestao do ar-saude-es (ADR 0009)
CREATE TABLE IF NOT EXISTS manifesto_ingestao (
    id_carga          integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    executado_em      timestamptz NOT NULL,
    fonte             text        NOT NULL REFERENCES dim_fonte (sigla),
    script            text        NOT NULL,
    arquivo_origem    text        NOT NULL,
    sha256            char(64)    NOT NULL,
    linhas            integer     NOT NULL CHECK (linhas >= 0),
    linhas_novas      integer     NOT NULL CHECK (linhas_novas >= 0),
    linhas_alteradas  integer     NOT NULL CHECK (linhas_alteradas >= 0),
    inicio_utc        timestamptz,
    fim_utc           timestamptz,
    carregado_em      timestamptz NOT NULL DEFAULT now(),
    CHECK (linhas_novas + linhas_alteradas <= linhas)
);
COMMENT ON TABLE manifesto_ingestao IS 'Cada arquivo carregado: fonte, script, nome, SHA-256, linhas lidas, novas e alteradas, e o período dos dados. executado_em é o início da execução, igual para todos os arquivos dela.';
CREATE INDEX IF NOT EXISTS idx_manifesto_execucao ON manifesto_ingestao (fonte, executado_em);
