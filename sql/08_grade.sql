-- 08_grade.sql
-- Tabelas da chuva em grade no contrato (esquema marts), calculadas no BigQuery e carregadas pelo etl/load_grid.py,
-- que roda este arquivo sozinho (ADR 0010, #150). Pode ser rodado de novo sem efeito colateral.
-- A descrição de cada coluna está no catálogo: dbt/models/grade/_grade.yml.

CREATE SCHEMA IF NOT EXISTS marts;

CREATE TABLE IF NOT EXISTS marts.grade_chuva_diaria_regiao (
    data                   date             NOT NULL,
    nivel                  text             NOT NULL,
    regiao                 text             NOT NULL,
    id_municipio           integer,
    chuva_mm               double precision NOT NULL,
    fracao_com_pluviometro double precision NOT NULL,
    PRIMARY KEY (nivel, regiao, data)
);

CREATE TABLE IF NOT EXISTS marts.grade_climatologia_mensal_regiao (
    nivel            text             NOT NULL,
    regiao           text             NOT NULL,
    id_municipio     integer,
    mes_do_ano       integer          NOT NULL,
    chuva_media_mm   double precision NOT NULL,
    desvio_padrao_mm double precision,
    n_anos           integer          NOT NULL,
    ano_inicio       integer          NOT NULL,
    ano_fim          integer          NOT NULL,
    PRIMARY KEY (nivel, regiao, mes_do_ano)
);

CREATE TABLE IF NOT EXISTS marts.grade_anomalia_mensal_regiao (
    nivel                  text             NOT NULL,
    regiao                 text             NOT NULL,
    id_municipio           integer,
    mes                    date             NOT NULL,
    ano                    integer          NOT NULL,
    mes_do_ano             integer          NOT NULL,
    chuva_mm               double precision NOT NULL,
    climatologia_mm        double precision NOT NULL,
    anomalia_mm            double precision,
    razao                  double precision,
    n_dias                 integer          NOT NULL,
    dias_do_mes            integer          NOT NULL,
    mes_fechado            boolean          NOT NULL,
    fracao_com_pluviometro double precision NOT NULL,
    PRIMARY KEY (nivel, regiao, mes)
);

-- Colunas que entraram depois (#167, 30/12/2026): valem para a tabela nova e para a que já existe
ALTER TABLE marts.grade_climatologia_mensal_regiao
    ADD COLUMN IF NOT EXISTS dias_com_chuva_medio double precision;
ALTER TABLE marts.grade_anomalia_mensal_regiao
    ADD COLUMN IF NOT EXISTS dias_com_chuva        double precision,
    ADD COLUMN IF NOT EXISTS dias_com_chuva_normal double precision,
    ADD COLUMN IF NOT EXISTS maior_chuva_dia_mm    double precision;

COMMENT ON TABLE marts.grade_chuva_diaria_regiao IS 'Chuva do dia (10h da véspera às 9h) em cada município, região e no estado: estimativa em grade do MERGE, CPTEC/INPE, agregada pelo chuva-es, CC BY-SA 4.0. Marca cerca de 20% a menos que as estações. Filtre por um nível.';
COMMENT ON TABLE marts.grade_climatologia_mensal_regiao IS 'Normal da grade: chuva média de cada mês, de 1998 a 2025. MERGE, CPTEC/INPE, agregado pelo chuva-es, CC BY-SA 4.0. Não compare com as estações.';
COMMENT ON TABLE marts.grade_anomalia_mensal_regiao IS 'Chuva de cada mês contra o normal da grade (1998 a 2025); nula no mês em curso. MERGE, CPTEC/INPE, agregado pelo chuva-es, CC BY-SA 4.0. Filtre por um nível.';
