-- 04_views.sql
-- Views para o consumo dos dados (Power BI e análises), conforme a ADR 0004.
-- Idempotente: recria todas as views com a definição atual.
--
-- A base, vw_chuva_mensal_estacao, é uma view MATERIALIZADA: guarda o resultado pronto (2.468 linhas, com a série até 30/11/2026), em vez
-- de agregar as 3,6 milhões de medições horárias a cada consulta (ADR 0007, revisão de 12/12/2026). Ela é
-- atualizada pelo etl/load_measurements.py no fim de cada carga (REFRESH MATERIALIZED VIEW).
-- Para recriá-la, ela é apagada com CASCADE, o que apaga também as views que dependem dela, inclusive as de
-- 05_views_espaciais.sql: depois deste script, rode sempre o 05.

SET client_encoding = 'UTF8';

-- Apaga a base, seja ela uma view comum (versões anteriores) ou materializada, com tudo o que depende dela
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_matviews WHERE matviewname = 'vw_chuva_mensal_estacao') THEN
        DROP MATERIALIZED VIEW vw_chuva_mensal_estacao CASCADE;
    ELSIF EXISTS (SELECT 1 FROM pg_views WHERE viewname = 'vw_chuva_mensal_estacao') THEN
        DROP VIEW vw_chuva_mensal_estacao CASCADE;
    END IF;
END $$;

-- Chuva mensal por estação, no horário de Vitória (materializada)
CREATE MATERIALIZED VIEW vw_chuva_mensal_estacao AS
-- As horas dos zeros suspeitos (03b_trechos_suspeitos.sql) contam como sem registro (ADR 0006, revisão de 31/12/2026)
WITH suspeitos AS (
    SELECT e.id_estacao, t.inicio_utc, t.fim_utc
    FROM trecho_suspeito AS t
    JOIN dim_fonte   AS f ON f.sigla = t.sigla_fonte
    JOIN dim_estacao AS e ON e.id_fonte = f.id_fonte AND e.codigo = t.codigo_estacao
),
mensal AS (
    SELECT m.id_estacao,
           date_trunc('month', m.data_hora_utc AT TIME ZONE 'America/Sao_Paulo')::date AS mes,
           sum(m.valor) FILTER (WHERE s.id_estacao IS NULL)   AS total_mm,
           count(m.valor) FILTER (WHERE s.id_estacao IS NULL) AS horas_com_registro
    FROM f_medicao AS m
    JOIN dim_variavel AS v USING (id_variavel)
    LEFT JOIN suspeitos AS s ON s.id_estacao = m.id_estacao AND m.data_hora_utc BETWEEN s.inicio_utc AND s.fim_utc
    WHERE v.codigo = 'precipitacao'
    GROUP BY m.id_estacao, mes
),
com_horas_do_mes AS (
    SELECT mensal.*,
           (extract(epoch FROM ((mes::timestamp + interval '1 month') AT TIME ZONE 'America/Sao_Paulo')
                             - (mes::timestamp AT TIME ZONE 'America/Sao_Paulo')) / 3600)::int AS horas_do_mes
    FROM mensal
),
com_completude AS (
    SELECT com_horas_do_mes.*,
           horas_com_registro::numeric / horas_do_mes AS completude
    FROM com_horas_do_mes
)
SELECT id_estacao, mes, total_mm, horas_com_registro, horas_do_mes, completude,
       CASE
           WHEN completude < 0.75 THEN 'excluído'
           WHEN completude < 0.90 THEN 'válido, baixa confiança'
           ELSE 'válido'
       END AS classe
FROM com_completude;

-- Índice único: acelera as junções por estação e mês e permite, no futuro, o REFRESH ... CONCURRENTLY
CREATE UNIQUE INDEX idx_chuva_mensal_estacao ON vw_chuva_mensal_estacao (id_estacao, mes);

-- Estatísticas para o planejador de consultas: sem elas, logo depois da criação, ele estima mal o tamanho da
-- view e escolhe planos muito lentos para as views de cima (a anomalia regional levava 7 a 11 s, contra 0,3 s)
ANALYZE vw_chuva_mensal_estacao;

COMMENT ON MATERIALIZED VIEW vw_chuva_mensal_estacao IS
    'Chuva mensal por estação, no horário de Vitória (ADR 0004): total, horas com registro, horas do mês pelo calendário (considera o horário de verão), completude e classe (válido >= 90%; baixa confiança de 75% a 90%; excluído < 75%). Materializada: atualizada pelo etl/load_measurements.py no fim de cada carga.';


-- Climatologia mensal por estação: média dos meses válidos, com mínimo de 5 anos (ADR 0004)
CREATE OR REPLACE VIEW vw_climatologia_mensal_estacao AS
SELECT id_estacao,
       extract(month FROM mes)::int AS mes_do_ano,
       avg(total_mm)                AS chuva_media_mm,
       count(*)                     AS n_anos,
       min(extract(year FROM mes))::int AS ano_inicio,
       max(extract(year FROM mes))::int AS ano_fim
FROM vw_chuva_mensal_estacao
WHERE classe <> 'excluído'
GROUP BY id_estacao, mes_do_ano
HAVING count(*) >= 5;

COMMENT ON VIEW vw_climatologia_mensal_estacao IS
    'Chuva média de cada mês do ano, por estação, com os meses válidos (inclusive os de baixa confiança). Só entram estações com pelo menos 5 anos válidos naquele mês (ADR 0004).';

-- Climatologia mensal por região: média simples entre as estações da região (ADR 0004)
-- e, no nível do estado, média simples das macrorregiões (ADR 0005)
CREATE OR REPLACE VIEW vw_climatologia_mensal_regiao AS
WITH estacao_regiao AS (
    SELECT c.*,
           mi.nome AS microrregiao,
           ma.nome AS macrorregiao
    FROM vw_climatologia_mensal_estacao AS c
    JOIN dim_estacao      AS e  USING (id_estacao)
    JOIN dim_municipio    AS mu USING (id_municipio)
    JOIN dim_microrregiao AS mi USING (id_microrregiao)
    JOIN dim_macrorregiao AS ma USING (id_macrorregiao)
),
macro AS (
    SELECT macrorregiao AS regiao, mes_do_ano,
           avg(chuva_media_mm) AS chuva_media_mm,
           count(*)        AS n_estacoes,
           min(n_anos)     AS n_anos_min,
           max(n_anos)     AS n_anos_max,
           min(ano_inicio) AS ano_inicio,
           max(ano_fim)    AS ano_fim
    FROM estacao_regiao
    GROUP BY macrorregiao, mes_do_ano
)
SELECT 'macrorregião' AS nivel, regiao, mes_do_ano,
       chuva_media_mm, n_estacoes, n_anos_min, n_anos_max, ano_inicio, ano_fim
FROM macro
UNION ALL
SELECT 'microrregião', microrregiao, mes_do_ano,
       avg(chuva_media_mm), count(*), min(n_anos), max(n_anos), min(ano_inicio), max(ano_fim)
FROM estacao_regiao
GROUP BY microrregiao, mes_do_ano
UNION ALL
SELECT 'estado', 'Espírito Santo', mes_do_ano,
       avg(chuva_media_mm), sum(n_estacoes)::bigint, min(n_anos_min), max(n_anos_max), min(ano_inicio), max(ano_fim)
FROM macro
GROUP BY mes_do_ano
HAVING count(*) = (SELECT count(*) FROM dim_macrorregiao);

COMMENT ON VIEW vw_climatologia_mensal_regiao IS
    'Chuva média de cada mês do ano por estado, macro e microrregião. Regiões: média simples das climatologias das estações da região (ADR 0004). Estado: média simples das climatologias das macrorregiões, só nos meses em que todas têm valor (ADR 0005). Inclui o número de estações, o mínimo e o máximo de anos usados e o primeiro e o último ano com dados.';


-- Anomalia mensal por estação: razão entre a chuva do mês e a climatologia da estação naquele mês (ADR 0006)
CREATE OR REPLACE VIEW vw_anomalia_mensal_estacao AS
SELECT c.id_estacao,
       c.mes,
       extract(year FROM c.mes)::int             AS ano,
       cl.mes_do_ano,
       c.total_mm,
       cl.chuva_media_mm                         AS climatologia_mm,
       c.total_mm / NULLIF(cl.chuva_media_mm, 0) AS razao,
       c.classe
FROM vw_chuva_mensal_estacao AS c
JOIN vw_climatologia_mensal_estacao AS cl
  ON cl.id_estacao = c.id_estacao
 AND cl.mes_do_ano = extract(month FROM c.mes)::int
WHERE c.classe <> 'excluído';

COMMENT ON VIEW vw_anomalia_mensal_estacao IS
    'Anomalia de cada mês por estação (ADR 0006): razão entre a chuva do mês e a climatologia da estação naquele mês do calendário (1 = normal; 0,8 = 80% do normal). Só os meses não excluídos de estações com climatologia naquele mês; os de baixa confiança aparecem na coluna classe.';


-- Controle de qualidade das anomalias por estação (#48): consistência espacial com as outras estações do estado no mesmo mês
CREATE OR REPLACE VIEW vw_qc_anomalia_estacao AS
WITH comparacao AS (
    SELECT a.id_estacao,
           a.mes,
           a.razao,
           a.climatologia_mm,
           percentile_cont(0.5) WITHIN GROUP (ORDER BY o.razao) AS mediana_outras,
           count(o.razao)                                       AS n_outras
    FROM vw_anomalia_mensal_estacao AS a
    LEFT JOIN vw_anomalia_mensal_estacao AS o
           ON o.mes = a.mes
          AND o.id_estacao <> a.id_estacao
    GROUP BY a.id_estacao, a.mes, a.razao, a.climatologia_mm
)
SELECT id_estacao,
       mes,
       razao,
       mediana_outras,
       n_outras,
       CASE
           WHEN n_outras < 5                                THEN 'sem vizinhas suficientes'
           WHEN climatologia_mm < 50                        THEN 'não julgado: mês seco'
           WHEN razao < 0.1 AND mediana_outras >= 0.5       THEN 'suspeito: abaixo das vizinhas'
           WHEN razao > 2 AND razao > 4 * mediana_outras    THEN 'suspeito: acima das vizinhas'
           ELSE 'consistente'
       END AS situacao,
       coalesce(n_outras >= 5
                AND climatologia_mm >= 50
                AND ((razao < 0.1 AND mediana_outras >= 0.5)
                     OR (razao > 2 AND razao > 4 * mediana_outras)), false) AS suspeito
FROM comparacao;

COMMENT ON VIEW vw_qc_anomalia_estacao IS
    'Controle de qualidade das anomalias por estação (#48): compara a razão de cada estação com a mediana das razões das outras estações do estado no mesmo mês (mínimo de 5), só nos meses em que a climatologia da estação é de pelo menos 50 mm (na estação seca, a razão é instável e a chuva é irregular no espaço). Suspeito para baixo: razão < 0,1 com mediana >= 0,5. Suspeito para cima: razão > 2 e mais de 4 vezes a mediana. Os suspeitos ficam fora das anomalias regionais; os meses não julgados (sem vizinhas suficientes ou secos) são mantidos.';


-- Anomalia mensal por região (estado e macrorregiões), com a chuva em mm e o acumulado do ano (ADR 0006)
-- As colunas calculadas saem como double precision: divisões e médias de numeric acumulam dígitos além do que o
-- Power BI consegue ler (o tipo decimal do .NET tem cerca de 28 dígitos). Como o CREATE OR REPLACE não muda o tipo
-- de uma coluna, a view é apagada e recriada (nenhuma outra view depende dela).
DROP VIEW IF EXISTS vw_anomalia_mensal_regiao;
CREATE VIEW vw_anomalia_mensal_regiao AS
WITH estacao AS (
    -- anomalias das estações, sem os suspeitos do controle de qualidade (#48)
    SELECT a.id_estacao, a.mes, a.ano, a.mes_do_ano, a.razao, a.classe,
           ma.nome AS macrorregiao
    FROM vw_anomalia_mensal_estacao AS a
    JOIN vw_qc_anomalia_estacao     AS q  USING (id_estacao, mes)
    JOIN dim_estacao                AS e  USING (id_estacao)
    JOIN dim_municipio              AS mu USING (id_municipio)
    JOIN dim_microrregiao           AS mi USING (id_microrregiao)
    JOIN dim_macrorregiao           AS ma USING (id_macrorregiao)
    WHERE NOT q.suspeito
      AND a.razao IS NOT NULL
),
macro AS (
    -- média das razões das estações válidas (mínimo de 1) e conversão para mm pela climatologia regional
    SELECT 'macrorregião'::text           AS nivel,
           s.macrorregiao                 AS regiao,
           s.mes, s.ano, s.mes_do_ano,
           avg(s.razao)                   AS razao,
           avg(s.razao) * c.chuva_media_mm AS chuva_mm,
           c.chuva_media_mm               AS climatologia_mm,
           count(*)                       AS n_estacoes,
           count(*) FILTER (WHERE s.classe = 'válido, baixa confiança') AS n_baixa_confianca,
           NULL::bigint                   AS n_macrorregioes
    FROM estacao AS s
    JOIN vw_climatologia_mensal_regiao AS c
      ON c.nivel = 'macrorregião'
     AND c.regiao = s.macrorregiao
     AND c.mes_do_ano = s.mes_do_ano
    GROUP BY s.macrorregiao, s.mes, s.ano, s.mes_do_ano, c.chuva_media_mm
),
estado AS (
    -- média da chuva em mm das macrorregiões (ADR 0005). Com uma macrorregião sem valor, ela entra com a
    -- anomalia média das outras sobre a sua climatologia (revisão de 03/12/2026 da ADR 0006); o estado exige
    -- todas as macrorregiões menos uma. Com todas presentes, o segundo termo é zero e o cálculo é o da ADR 0005.
    SELECT 'estado'::text         AS nivel,
           'Espírito Santo'::text AS regiao,
           m.mes, m.ano, m.mes_do_ano,
           (sum(m.chuva_mm) + avg(m.razao) * (n.total * c.chuva_media_mm - sum(m.climatologia_mm)))
               / n.total / NULLIF(c.chuva_media_mm, 0)                AS razao,
           (sum(m.chuva_mm) + avg(m.razao) * (n.total * c.chuva_media_mm - sum(m.climatologia_mm)))
               / n.total                                              AS chuva_mm,
           c.chuva_media_mm                                           AS climatologia_mm,
           sum(m.n_estacoes)::bigint                                  AS n_estacoes,
           sum(m.n_baixa_confianca)::bigint                           AS n_baixa_confianca,
           count(*)                                                   AS n_macrorregioes
    FROM macro AS m
    CROSS JOIN (SELECT count(*) AS total FROM dim_macrorregiao) AS n
    JOIN vw_climatologia_mensal_regiao AS c
      ON c.nivel = 'estado'
     AND c.mes_do_ano = m.mes_do_ano
    GROUP BY m.mes, m.ano, m.mes_do_ano, c.chuva_media_mm, n.total
    HAVING count(*) >= n.total - 1
),
mensal AS (
    SELECT * FROM macro
    UNION ALL
    SELECT * FROM estado
)
SELECT nivel,
       regiao,
       mes,
       ano,
       mes_do_ano,
       razao::double precision           AS razao,
       chuva_mm::double precision        AS chuva_mm,
       climatologia_mm::double precision AS climatologia_mm,
       n_estacoes,
       n_baixa_confianca,
       (sum(chuva_mm)        OVER ano_ate_o_mes)::double precision AS acumulado_mm,
       (sum(climatologia_mm) OVER ano_ate_o_mes)::double precision AS acumulado_medio_mm,
       count(*)              OVER ano_ate_o_mes                    AS n_meses_acumulado,
       (sum(chuva_mm) OVER ano_ate_o_mes
           / NULLIF(sum(climatologia_mm) OVER ano_ate_o_mes, 0))::double precision AS razao_acumulada,
       n_macrorregioes
FROM mensal
WINDOW ano_ate_o_mes AS (PARTITION BY nivel, regiao, ano ORDER BY mes);

COMMENT ON VIEW vw_anomalia_mensal_regiao IS
    'Anomalia mensal do estado e das macrorregiões (ADR 0006): razão = média das razões das estações válidas e não suspeitas (#48), com mínimo de 1; chuva em mm = razão × climatologia regional; estado = média em mm das 4 macrorregiões (ADR 0005); com uma ausente, ela entra com a anomalia média das outras, e n_macrorregioes mostra quantas tinham valor (revisão de 03/12/2026 da ADR 0006). O acumulado do ano soma só os meses com valor e é comparado com a climatologia dos mesmos meses (razao_acumulada; 1 = normal).';
