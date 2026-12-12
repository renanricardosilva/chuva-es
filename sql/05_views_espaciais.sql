-- 05_views_espaciais.sql
-- Views espaciais para os mapas no QGIS (Etapa 5): regiões dissolvidas a partir dos municípios e estações
-- com a chuva média anual. Depende das views de 04_views.sql. Idempotente (CREATE OR REPLACE).

SET client_encoding = 'UTF8';

-- Microrregiões: a união dos limites dos municípios de cada uma, com a chuva média anual (ADR 0004)
CREATE OR REPLACE VIEW vw_microrregiao_mapa AS
WITH limites AS (
    SELECT mi.id_microrregiao,
           mi.nome,
           ma.nome AS macrorregiao,
           count(*) AS n_municipios,
           ST_Multi(ST_Union(mu.geom))::geometry(MultiPolygon, 4674) AS geom_completa
    FROM dim_municipio    AS mu
    JOIN dim_microrregiao AS mi USING (id_microrregiao)
    JOIN dim_macrorregiao AS ma USING (id_macrorregiao)
    GROUP BY mi.id_microrregiao, mi.nome, ma.nome
),
-- Recorte para o mapa: fora as ilhas oceânicas de Trindade e Martim Vaz (município de Vitória), a mais de
-- 1.000 km da costa. ST_Dump separa as partes e fica só o que está a oeste de -39° (ADR 0007).
recorte AS (
    SELECT l.id_microrregiao,
           ST_Multi(ST_Collect(p.geom))::geometry(MultiPolygon, 4674) AS geom
    FROM limites AS l
    CROSS JOIN LATERAL ST_Dump(l.geom_completa) AS p
    WHERE ST_XMin(p.geom) < -39
    GROUP BY l.id_microrregiao
),
-- Estações operantes hoje, segundo o catálogo do INMET (situacao = 'Operante'); ver o mapa da rede (ADR 0007)
operantes AS (
    SELECT mu.id_microrregiao,
           count(*) AS n_estacoes_operantes
    FROM dim_estacao   AS e
    JOIN dim_municipio AS mu USING (id_municipio)
    WHERE e.situacao = 'Operante'
    GROUP BY mu.id_microrregiao
),
clima AS (
    SELECT regiao,
           sum(chuva_media_mm)::double precision AS chuva_anual_mm,
           max(n_estacoes)                       AS n_estacoes
    FROM vw_climatologia_mensal_regiao
    WHERE nivel = 'microrregião'
    GROUP BY regiao
)
SELECT l.id_microrregiao,
       l.nome,
       l.macrorregiao,
       l.n_municipios,
       c.chuva_anual_mm,
       coalesce(c.n_estacoes, 0) AS n_estacoes,
       (ST_Area(r.geom::geography) / 1e6)::double precision AS area_km2,
       -- Generalização cartográfica: ~100 m de tolerância (0,001°), invisível em 1:2.000.000 (1 mm = 2 km);
       -- a área acima é calculada sobre a geometria completa (ADR 0007, revisão de 12/12/2026)
       ST_Multi(ST_SimplifyPreserveTopology(r.geom, 0.001))::geometry(MultiPolygon, 4674) AS geom,
       coalesce(o.n_estacoes_operantes, 0) AS n_estacoes_operantes
FROM limites AS l
JOIN recorte AS r ON r.id_microrregiao = l.id_microrregiao
LEFT JOIN operantes AS o ON o.id_microrregiao = l.id_microrregiao
LEFT JOIN clima AS c ON c.regiao = l.nome;

COMMENT ON VIEW vw_microrregiao_mapa IS
    'Microrregiões do ES com o limite dissolvido dos municípios (SIRGAS 2000), a chuva média anual (soma da climatologia mensal da região, ADR 0004), o número de estações e a área em km² do que está desenhado. A geometria e a área não incluem as ilhas oceânicas de Trindade e Martim Vaz (ADR 0007). Sem estação, a chuva fica vazia (Central Sul). n_estacoes_operantes conta as estações operantes hoje no catálogo do INMET (zero é zero, e não ausência de dado).';

-- Macrorregiões: a mesma ideia, um nível acima
CREATE OR REPLACE VIEW vw_macrorregiao_mapa AS
WITH limites AS (
    SELECT ma.id_macrorregiao,
           ma.nome,
           count(*) AS n_municipios,
           ST_Multi(ST_Union(mu.geom))::geometry(MultiPolygon, 4674) AS geom_completa
    FROM dim_municipio    AS mu
    JOIN dim_microrregiao AS mi USING (id_microrregiao)
    JOIN dim_macrorregiao AS ma USING (id_macrorregiao)
    GROUP BY ma.id_macrorregiao, ma.nome
),
-- Recorte para o mapa: fora as ilhas oceânicas de Trindade e Martim Vaz (município de Vitória), a mais de
-- 1.000 km da costa. ST_Dump separa as partes e fica só o que está a oeste de -39° (ADR 0007).
recorte AS (
    SELECT l.id_macrorregiao,
           ST_Multi(ST_Collect(p.geom))::geometry(MultiPolygon, 4674) AS geom
    FROM limites AS l
    CROSS JOIN LATERAL ST_Dump(l.geom_completa) AS p
    WHERE ST_XMin(p.geom) < -39
    GROUP BY l.id_macrorregiao
),
-- Estações operantes hoje, segundo o catálogo do INMET (situacao = 'Operante'); ver o mapa da rede (ADR 0007)
operantes AS (
    SELECT mi.id_macrorregiao,
           count(*) AS n_estacoes_operantes
    FROM dim_estacao      AS e
    JOIN dim_municipio    AS mu USING (id_municipio)
    JOIN dim_microrregiao AS mi USING (id_microrregiao)
    WHERE e.situacao = 'Operante'
    GROUP BY mi.id_macrorregiao
),
clima AS (
    SELECT regiao,
           sum(chuva_media_mm)::double precision AS chuva_anual_mm,
           max(n_estacoes)                       AS n_estacoes
    FROM vw_climatologia_mensal_regiao
    WHERE nivel = 'macrorregião'
    GROUP BY regiao
)
SELECT l.id_macrorregiao,
       l.nome,
       l.n_municipios,
       c.chuva_anual_mm,
       coalesce(c.n_estacoes, 0) AS n_estacoes,
       (ST_Area(r.geom::geography) / 1e6)::double precision AS area_km2,
       -- Generalização cartográfica: ~100 m de tolerância (0,001°), invisível em 1:2.000.000 (1 mm = 2 km);
       -- a área acima é calculada sobre a geometria completa (ADR 0007, revisão de 12/12/2026)
       ST_Multi(ST_SimplifyPreserveTopology(r.geom, 0.001))::geometry(MultiPolygon, 4674) AS geom,
       coalesce(o.n_estacoes_operantes, 0) AS n_estacoes_operantes
FROM limites AS l
JOIN recorte AS r ON r.id_macrorregiao = l.id_macrorregiao
LEFT JOIN operantes AS o ON o.id_macrorregiao = l.id_macrorregiao
LEFT JOIN clima AS c ON c.regiao = l.nome;

COMMENT ON VIEW vw_macrorregiao_mapa IS
    'Macrorregiões do ES com o limite dissolvido dos municípios (SIRGAS 2000), a chuva média anual, o número de estações e a área em km² do que está desenhado. A geometria e a área não incluem as ilhas oceânicas de Trindade e Martim Vaz (ADR 0007). n_estacoes_operantes conta as estações operantes hoje no catálogo do INMET.';

-- Estações: o ponto, a localização administrativa, a chuva média anual e os anos de dados
CREATE OR REPLACE VIEW vw_estacao_mapa AS
SELECT e.id_estacao,
       e.codigo,
       e.nome,
       mu.nome AS municipio,
       mi.nome AS microrregiao,
       ma.nome AS macrorregiao,
       e.altitude_m,
       e.data_inicio_operacao,
       e.situacao,
       c.chuva_anual_mm,
       c.anos_min,
       c.anos_max,
       c.ano_inicio,
       c.ano_fim,
       e.geom
FROM dim_estacao      AS e
JOIN dim_municipio    AS mu USING (id_municipio)
JOIN dim_microrregiao AS mi USING (id_microrregiao)
JOIN dim_macrorregiao AS ma USING (id_macrorregiao)
LEFT JOIN (
    SELECT id_estacao,
           sum(chuva_media_mm)::double precision AS chuva_anual_mm,
           min(n_anos)     AS anos_min,
           max(n_anos)     AS anos_max,
           min(ano_inicio) AS ano_inicio,
           max(ano_fim)    AS ano_fim
    FROM vw_climatologia_mensal_estacao
    GROUP BY id_estacao
) AS c USING (id_estacao);

COMMENT ON VIEW vw_estacao_mapa IS
    'Estações com o município e as regiões, a chuva média anual (soma da climatologia mensal da estação) e o mínimo e o máximo de anos válidos usados por mês.';


-- Anomalia anual por macrorregião, para o mapa da anomalia de um ano (A5): o acumulado do ano comparado com a
-- média dos mesmos meses, no último mês com dado de cada ano (ADR 0006). Uma linha por macrorregião e ano;
-- o id combina os dois, porque o QGIS precisa de um identificador único.
CREATE OR REPLACE VIEW vw_anomalia_anual_macro_mapa AS
WITH ultimo_mes AS (
    SELECT DISTINCT ON (regiao, ano)
           regiao, ano, mes, n_meses_acumulado, acumulado_mm, acumulado_medio_mm, razao_acumulada
    FROM vw_anomalia_mensal_regiao
    WHERE nivel = 'macrorregião'
    ORDER BY regiao, ano, mes DESC
),
-- O estado no mesmo ano, para o título do mapa: repetido nas 4 linhas de cada ano
estado AS (
    SELECT DISTINCT ON (ano)
           ano, n_meses_acumulado, razao_acumulada
    FROM vw_anomalia_mensal_regiao
    WHERE nivel = 'estado'
    ORDER BY ano, mes DESC
)
SELECT (m.id_macrorregiao * 10000 + u.ano)::integer          AS id,
       m.id_macrorregiao,
       m.nome,
       u.ano,
       u.mes                                                AS ultimo_mes,
       u.n_meses_acumulado                                  AS n_meses,
       u.acumulado_mm,
       u.acumulado_medio_mm,
       ((u.razao_acumulada - 1) * 100)::double precision    AS anomalia_pct,
       m.geom,
       ((e.razao_acumulada - 1) * 100)::double precision    AS estado_anomalia_pct,
       e.n_meses_acumulado                                  AS estado_n_meses
FROM vw_macrorregiao_mapa AS m
JOIN ultimo_mes AS u ON u.regiao = m.nome
LEFT JOIN estado AS e ON e.ano = u.ano;

COMMENT ON VIEW vw_anomalia_anual_macro_mapa IS
    'Anomalia anual das macrorregiões (ADR 0006): o acumulado do ano até o último mês com dado, comparado com a climatologia dos mesmos meses, em % (0 = igual à média). n_meses mostra quantos meses entraram. Uma linha por macrorregião e ano; id = id_macrorregiao × 10000 + ano. estado_anomalia_pct e estado_n_meses repetem o estado no mesmo ano, para o título do mapa.';

-- Anomalia anual por estação, para o mesmo mapa: a soma da chuva dos meses válidos e não suspeitos do ano,
-- comparada com a soma das médias desses mesmos meses na estação.
CREATE OR REPLACE VIEW vw_anomalia_anual_estacao_mapa AS
WITH anual AS (
    SELECT a.id_estacao,
           a.ano,
           count(*)               AS n_meses,
           sum(a.total_mm)        AS chuva_mm,
           sum(a.climatologia_mm) AS chuva_media_mm
    FROM vw_anomalia_mensal_estacao AS a
    JOIN vw_qc_anomalia_estacao     AS q USING (id_estacao, mes)
    WHERE NOT q.suspeito
    GROUP BY a.id_estacao, a.ano
)
SELECT (e.id_estacao * 10000 + an.ano)::integer                                    AS id,
       e.id_estacao,
       e.codigo,
       e.nome,
       an.ano,
       an.n_meses,
       an.chuva_mm::double precision                                              AS chuva_mm,
       an.chuva_media_mm::double precision                                        AS chuva_media_mm,
       ((an.chuva_mm / NULLIF(an.chuva_media_mm, 0) - 1) * 100)::double precision AS anomalia_pct,
       e.geom
FROM anual AS an
JOIN dim_estacao AS e USING (id_estacao);

COMMENT ON VIEW vw_anomalia_anual_estacao_mapa IS
    'Anomalia anual de cada estação: a chuva dos meses válidos e não suspeitos do ano, comparada com a climatologia da estação nos mesmos meses, em %. n_meses mostra quantos meses entraram (um ano com poucos meses é menos confiável). Uma linha por estação e ano; id = id_estacao × 10000 + ano.';
