-- paridade_dbt.sql
-- Paridade entre as tabelas do contrato (esquema marts, criadas pelo dbt) e as views atuais (ADR 0009, #118).
-- Rode depois do dbt build:  psql -U postgres -d ambiental_es -P pager=off -f sql/paridade_dbt.sql
-- Paridade de 100% = mesmo número de linhas, nenhuma linha só de um lado (comparação de todas as colunas
-- em comum, linha a linha), mesma soma da chuva e diferença máxima igual a zero na coluna principal
-- (a chuva; na anomalia por estação, a razão).

SET client_encoding = 'UTF8';

WITH
-- 1. Chuva mensal por estação (todas as colunas da view)
c_v AS (SELECT id_estacao, mes, total_mm, horas_com_registro, horas_do_mes, completude, classe FROM public.vw_chuva_mensal_estacao),
c_m AS (SELECT id_estacao, mes, total_mm, horas_com_registro, horas_do_mes, completude, classe FROM marts.chuva_mensal_estacao),
-- 2. Climatologia mensal por região
k_v AS (SELECT * FROM public.vw_climatologia_mensal_regiao),
k_m AS (SELECT nivel, regiao, mes_do_ano, chuva_media_mm, n_estacoes, n_anos_min, n_anos_max, ano_inicio, ano_fim FROM marts.climatologia_mensal_regiao),
-- 3. Anomalia mensal por estação
a_v AS (SELECT * FROM public.vw_anomalia_mensal_estacao),
a_m AS (SELECT id_estacao, mes, ano, mes_do_ano, total_mm, climatologia_mm, razao, classe FROM marts.anomalia_mensal_estacao),
-- 4. Anomalia mensal por região
r_v AS (SELECT * FROM public.vw_anomalia_mensal_regiao),
r_m AS (SELECT nivel, regiao, mes, ano, mes_do_ano, razao, chuva_mm, climatologia_mm, n_estacoes, n_baixa_confianca,
               acumulado_mm, acumulado_medio_mm, n_meses_acumulado, razao_acumulada, n_macrorregioes
        FROM marts.anomalia_mensal_regiao),
-- 5. Controle de qualidade: os suspeitos marcados nas tabelas do contrato são os mesmos da view
q_v AS (SELECT id_estacao, mes FROM public.vw_qc_anomalia_estacao WHERE suspeito),
q_m AS (SELECT id_estacao, mes FROM marts.chuva_mensal_estacao WHERE suspeito),
q_a AS (SELECT id_estacao, mes FROM marts.anomalia_mensal_estacao WHERE suspeito),
-- 6. Estações: todas as estações do cadastro, uma vez cada
e_v AS (SELECT id_estacao, codigo AS codigo_estacao, nome AS nome_estacao FROM public.dim_estacao),
e_m AS (SELECT id_estacao, codigo_estacao, nome_estacao FROM marts.estacoes)

SELECT 'chuva_mensal_estacao' AS tabela,
       (SELECT count(*) FROM c_v) AS linhas_view, (SELECT count(*) FROM c_m) AS linhas_dbt,
       (SELECT count(*) FROM (SELECT * FROM c_v EXCEPT ALL SELECT * FROM c_m) x) AS so_na_view,
       (SELECT count(*) FROM (SELECT * FROM c_m EXCEPT ALL SELECT * FROM c_v) x) AS so_no_dbt,
       (SELECT round(sum(total_mm), 3) FROM c_v) AS soma_view, (SELECT round(sum(total_mm), 3) FROM c_m) AS soma_dbt,
       (SELECT coalesce(max(abs(v.total_mm - m.total_mm)), 0) FROM c_v v JOIN c_m m USING (id_estacao, mes)) AS dif_max
UNION ALL
SELECT 'climatologia_mensal_regiao',
       (SELECT count(*) FROM k_v), (SELECT count(*) FROM k_m),
       (SELECT count(*) FROM (SELECT * FROM k_v EXCEPT ALL SELECT * FROM k_m) x),
       (SELECT count(*) FROM (SELECT * FROM k_m EXCEPT ALL SELECT * FROM k_v) x),
       (SELECT round(sum(chuva_media_mm), 3) FROM k_v), (SELECT round(sum(chuva_media_mm), 3) FROM k_m),
       (SELECT coalesce(max(abs(v.chuva_media_mm - m.chuva_media_mm)), 0) FROM k_v v JOIN k_m m USING (nivel, regiao, mes_do_ano))
UNION ALL
SELECT 'anomalia_mensal_estacao',
       (SELECT count(*) FROM a_v), (SELECT count(*) FROM a_m),
       (SELECT count(*) FROM (SELECT * FROM a_v EXCEPT ALL SELECT * FROM a_m) x),
       (SELECT count(*) FROM (SELECT * FROM a_m EXCEPT ALL SELECT * FROM a_v) x),
       (SELECT round(sum(total_mm), 3) FROM a_v), (SELECT round(sum(total_mm), 3) FROM a_m),
       (SELECT coalesce(max(abs(v.razao - m.razao)), 0) FROM a_v v JOIN a_m m USING (id_estacao, mes))
UNION ALL
SELECT 'anomalia_mensal_regiao',
       (SELECT count(*) FROM r_v), (SELECT count(*) FROM r_m),
       (SELECT count(*) FROM (SELECT * FROM r_v EXCEPT ALL SELECT * FROM r_m) x),
       (SELECT count(*) FROM (SELECT * FROM r_m EXCEPT ALL SELECT * FROM r_v) x),
       (SELECT round(sum(chuva_mm)::numeric, 3) FROM r_v), (SELECT round(sum(chuva_mm)::numeric, 3) FROM r_m),
       (SELECT coalesce(max(abs(v.chuva_mm - m.chuva_mm)), 0)::numeric FROM r_v v JOIN r_m m USING (nivel, regiao, mes))
UNION ALL
SELECT 'suspeitos (chuva mensal)',
       (SELECT count(*) FROM q_v), (SELECT count(*) FROM q_m),
       (SELECT count(*) FROM (SELECT * FROM q_v EXCEPT ALL SELECT * FROM q_m) x),
       (SELECT count(*) FROM (SELECT * FROM q_m EXCEPT ALL SELECT * FROM q_v) x),
       NULL, NULL, NULL
UNION ALL
SELECT 'suspeitos (anomalia)',
       (SELECT count(*) FROM q_v), (SELECT count(*) FROM q_a),
       (SELECT count(*) FROM (SELECT * FROM q_v EXCEPT ALL SELECT * FROM q_a) x),
       (SELECT count(*) FROM (SELECT * FROM q_a EXCEPT ALL SELECT * FROM q_v) x),
       NULL, NULL, NULL
UNION ALL
SELECT 'estacoes',
       (SELECT count(*) FROM e_v), (SELECT count(*) FROM e_m),
       (SELECT count(*) FROM (SELECT * FROM e_v EXCEPT ALL SELECT * FROM e_m) x),
       (SELECT count(*) FROM (SELECT * FROM e_m EXCEPT ALL SELECT * FROM e_v) x),
       NULL, NULL, NULL;
