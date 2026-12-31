-- 03b_trechos_suspeitos.sql
-- Trechos em que a estação registrou zero de chuva por muitos dias, enquanto choveu em volta: provável pluviômetro
-- entupido ou parado. A chuva dessas horas é tratada como AUSENTE em toda conta (decisão do PO, ADR 0006, #153).
-- As medições originais continuam intactas em f_medicao.
--
-- A lista vem da regra do etl/zeros_suspeitos.py: 10 dias medidos ou mais com zero e, nesses dias, 20 mm ou mais
-- na grade do MERGE no município, espalhados por 3 dias ou mais. Rode-o depois de cada carga: ele mostra o que falta aqui.
-- As horas estão em UTC, no dia do MERGE (13h da véspera a 12h da data).
-- Rode antes do 04_views.sql. Idempotente: a lista do banco fica igual à deste arquivo.

SET client_encoding = 'UTF8';

CREATE TABLE IF NOT EXISTS trecho_suspeito (
    sigla_fonte    text        NOT NULL,
    codigo_estacao text        NOT NULL,
    inicio_utc     timestamptz NOT NULL,
    fim_utc        timestamptz NOT NULL,
    conclusao      text        NOT NULL CHECK (conclusao IN ('defeito provável', 'duvidoso')),
    motivo         text        NOT NULL,
    conferido_em   date        NOT NULL,
    PRIMARY KEY (sigla_fonte, codigo_estacao, inicio_utc),
    CHECK (fim_utc > inicio_utc)
);

COMMENT ON TABLE trecho_suspeito IS
    'Trechos de zeros suspeitos na chuva das estações, conferidos um a um: a chuva dessas horas é tratada como ausente (ADR 0006, #153).';

BEGIN;
TRUNCATE trecho_suspeito;
INSERT INTO trecho_suspeito (sigla_fonte, codigo_estacao, inicio_utc, fim_utc, conclusao, motivo, conferido_em) VALUES
    ('INMET', 'A615', '2009-02-01 13:00+00', '2009-02-12 12:00+00', 'duvidoso',
     'Grade: 23 mm em 5 dias. Vizinhas: Presidente Kennedy 2 mm, Vitória 0 mm, Santa Teresa 21 mm.', '2026-12-31'),
    ('INMET', 'A623', '2017-08-26 13:00+00', '2017-09-27 12:00+00', 'duvidoso',
     'Grade: 25 mm em 6 dias fracos. Vizinhas: São Mateus 81 mm em 17 dias, mas no litoral; Santa Teresa 8 mm.', '2026-12-31'),
    ('INMET', 'A613', '2018-01-04 13:00+00', '2018-01-18 12:00+00', 'defeito provável',
     'Grade: 25 mm em 5 dias (62 mm na célula). Vizinhas: Vitória 24 mm, Vila Velha 15 mm, Marilândia 9 mm. Período de falhas já conhecido.', '2026-12-31'),
    ('INMET', 'A615', '2020-11-21 13:00+00', '2020-12-09 12:00+00', 'defeito provável',
     'Grade: 48 mm em 11 dias. Vizinhas: Presidente Kennedy 34 mm em 5 dias, Santa Teresa 119 mm em 9 dias.', '2026-12-31'),
    ('INMET', 'A623', '2021-02-07 13:00+00', '2021-02-19 12:00+00', 'defeito provável',
     'Grade: 106 mm em 5 dias. Vizinhas: São Mateus 90 mm, Marilândia 115 mm, Linhares 106 mm.', '2026-12-31'),
    ('INMET', 'A616', '2026-04-23 13:00+00', '2026-06-24 12:00+00', 'defeito provável',
     'Grade: 28 mm em 9 dias (51 mm na célula, com pluviômetro). Vizinhas: Linhares 33 mm em 8 dias, Ecoporanga 18 mm, Marilândia 16 mm.', '2026-12-31'),
    ('INMET', 'A617', '2026-10-01 13:00+00', '2026-10-16 12:00+00', 'defeito provável',
     'Grade: 70 mm em 5 dias. Vizinhas: Presidente Kennedy 71 mm, Venda Nova do Imigrante 88 mm, Santa Teresa 61 mm.', '2026-12-31');
COMMIT;
