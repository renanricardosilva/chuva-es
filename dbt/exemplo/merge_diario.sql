-- Dados de EXEMPLO, inventados por uma fórmula, para testar os modelos da grade no PostgreSQL sem a nuvem.
-- Não são chuva de verdade. Têm a forma de fontes.merge_diario: as 950 células, de 01/12/2024 a 15/02/2026.
CREATE SCHEMA IF NOT EXISTS fontes;
DROP TABLE IF EXISTS fontes.merge_diario CASCADE;
CREATE TABLE fontes.merge_diario AS
SELECT dia::date                                                             AS data,
       (linha * 1001 + coluna)::bigint                                       AS id_celula,
       (-60.05 + linha * 0.1)::double precision                              AS latitude,
       (-120.05 + coluna * 0.1)::double precision                            AS longitude,
       (((linha + coluna + extract(doy FROM dia)::int) % 40) * 0.5)::double precision AS chuva_mm,
       (CASE WHEN (linha + coluna) % 5 = 0 THEN 1 ELSE 0 END)::bigint        AS estacoes
FROM generate_series(date '2024-12-01', date '2026-02-15', interval '1 day') AS dia
CROSS JOIN generate_series(386, 423) AS linha
CROSS JOIN generate_series(781, 805) AS coluna;
