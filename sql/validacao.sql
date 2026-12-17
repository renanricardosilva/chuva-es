-- Validação: o banco reproduz o notebook de exploração da A612 (2021–2025)?
-- Referência: notebooks/01-exploracao-vitoria.ipynb
-- Os meses e anos são agrupados em UTC, como no notebook (coluna 'Data' do CSV).

SET client_encoding = 'UTF8';

-- 1. Horas e horas sem registro de chuva, por ano
SELECT extract(year FROM m.data_hora_utc AT TIME ZONE 'UTC')::int AS ano,
       count(*) AS horas,
       count(*) - count(m.valor) AS sem_registro
FROM f_medicao AS m
JOIN dim_estacao AS e USING (id_estacao)
JOIN dim_variavel AS v USING (id_variavel)
WHERE e.codigo = 'A612'
  AND v.codigo = 'precipitacao'
  AND m.data_hora_utc >= '2021-01-01 00:00+00'
  AND m.data_hora_utc <  '2026-01-01 00:00+00'
GROUP BY ano
ORDER BY ano;


-- 2. Completude mensal da chuva e classificação dos meses (critério do notebook)
--    >= 90%: válido | 75% a 90%: baixa confiança | < 75%: excluído
WITH mensal AS (
    SELECT date_trunc('month', m.data_hora_utc AT TIME ZONE 'UTC') AS mes,
           count(m.valor)::numeric / count(*) AS completude
    FROM f_medicao AS m
    JOIN dim_estacao AS e USING (id_estacao)
    JOIN dim_variavel AS v USING (id_variavel)
    WHERE e.codigo = 'A612'
      AND v.codigo = 'precipitacao'
      AND m.data_hora_utc >= '2021-01-01 00:00+00'
      AND m.data_hora_utc <  '2026-01-01 00:00+00'
    GROUP BY mes
)
SELECT CASE
           WHEN completude < 0.75 THEN 'excluído'
           WHEN completude < 0.90 THEN 'válido, baixa confiança'
           ELSE 'válido'
       END AS classe,
       count(*) AS meses,
       string_agg(to_char(mes, 'MM/YYYY'), ', ' ORDER BY mes) AS quais
FROM mensal
GROUP BY classe
ORDER BY classe;


-- 3. Total anual de chuva, somando só os meses válidos (ranking anual do notebook)
WITH mensal AS (
    SELECT date_trunc('month', m.data_hora_utc AT TIME ZONE 'UTC') AS mes,
           sum(m.valor) AS total_mm,
           count(m.valor)::numeric / count(*) AS completude
    FROM f_medicao AS m
    JOIN dim_estacao AS e USING (id_estacao)
    JOIN dim_variavel AS v USING (id_variavel)
    WHERE e.codigo = 'A612'
      AND v.codigo = 'precipitacao'
      AND m.data_hora_utc >= '2021-01-01 00:00+00'
      AND m.data_hora_utc <  '2026-01-01 00:00+00'
    GROUP BY mes
)
SELECT extract(year FROM mes)::int AS ano,
       round(sum(total_mm), 1) AS total_mm,
       count(*) AS meses_validos
FROM mensal
WHERE completude >= 0.75
GROUP BY ano
ORDER BY total_mm DESC;

-- 4. Média, mínimo e máximo do total mensal de chuva, por mês do calendário (só meses válidos)
WITH mensal AS (
    SELECT date_trunc('month', m.data_hora_utc AT TIME ZONE 'UTC') AS mes,
           sum(m.valor) AS total_mm,
           count(m.valor)::numeric / count(*) AS completude
    FROM f_medicao AS m
    JOIN dim_estacao AS e USING (id_estacao)
    JOIN dim_variavel AS v USING (id_variavel)
    WHERE e.codigo = 'A612'
      AND v.codigo = 'precipitacao'
      AND m.data_hora_utc >= '2021-01-01 00:00+00'
      AND m.data_hora_utc <  '2026-01-01 00:00+00'
    GROUP BY mes
)
SELECT extract(month FROM mes)::int AS mes,
       round(avg(total_mm), 1) AS media_mm,
       round(min(total_mm), 1) AS min_mm,
       round(max(total_mm), 1) AS max_mm,
       count(*) AS n_anos
FROM mensal
WHERE completude >= 0.75
GROUP BY 1
ORDER BY 1;

-- 5. Efeito do fuso: total mensal de chuva agrupado em UTC (como o notebook) e no horário de Vitória
--    Mostra só os meses em que os dois totais diferem.
WITH utc AS (
    SELECT to_char(m.data_hora_utc AT TIME ZONE 'UTC', 'YYYY-MM') AS mes,
           sum(m.valor) AS total_mm
    FROM f_medicao AS m
    JOIN dim_estacao AS e USING (id_estacao)
    JOIN dim_variavel AS v USING (id_variavel)
    WHERE e.codigo = 'A612'
      AND v.codigo = 'precipitacao'
      AND m.data_hora_utc >= '2021-01-01 00:00+00'
      AND m.data_hora_utc <  '2026-01-01 00:00+00'
    GROUP BY mes
),
local AS (
    SELECT to_char(m.data_hora_utc AT TIME ZONE 'America/Sao_Paulo', 'YYYY-MM') AS mes,
           sum(m.valor) AS total_mm
    FROM f_medicao AS m
    JOIN dim_estacao AS e USING (id_estacao)
    JOIN dim_variavel AS v USING (id_variavel)
    WHERE e.codigo = 'A612'
      AND v.codigo = 'precipitacao'
      AND m.data_hora_utc >= '2021-01-01 00:00 America/Sao_Paulo'
      AND m.data_hora_utc <  '2026-01-01 00:00 America/Sao_Paulo'
    GROUP BY mes
)
SELECT mes,
       u.total_mm AS total_utc,
       l.total_mm AS total_local,
       l.total_mm - u.total_mm AS diferenca
FROM utc AS u
JOIN local AS l USING (mes)
WHERE l.total_mm <> u.total_mm
ORDER BY abs(l.total_mm - u.total_mm) DESC;

-- 6. Conferência da carga histórica (#29): nenhuma medição anterior ao início de operação da estação
SELECT e.codigo,
       e.data_inicio_operacao AS inicio_cadastro,
       min(m.data_hora_utc) AT TIME ZONE 'UTC' AS primeira_medicao_utc,
       count(*) FILTER (
           WHERE m.data_hora_utc < e.data_inicio_operacao::timestamp AT TIME ZONE 'UTC'
       ) AS medicoes_antes_do_inicio
FROM f_medicao AS m
JOIN dim_estacao AS e USING (id_estacao)
GROUP BY e.codigo, e.data_inicio_operacao
ORDER BY e.codigo;


-- 7. Anomalia por estação (#58): a média das razões de cada estação em cada mês do calendário deve ser exatamente 1,
--    porque a climatologia é a média dos mesmos meses que entram na razão
SELECT count(*)                   AS combinacoes_estacao_mes,
       round(min(media_razao), 6) AS menor_media,
       round(max(media_razao), 6) AS maior_media
FROM (
    SELECT id_estacao, mes_do_ano, avg(razao) AS media_razao
    FROM vw_anomalia_mensal_estacao
    GROUP BY id_estacao, mes_do_ano
) AS por_estacao_mes;

-- 8. Anomalia por estação (#58): os 5 meses mais acima e os 5 mais abaixo do normal
(SELECT 'acima' AS lado, e.codigo, a.mes, round(a.total_mm, 1) AS total_mm,
        round(a.climatologia_mm, 1) AS climatologia_mm, round(a.razao, 2) AS razao, a.classe
 FROM vw_anomalia_mensal_estacao AS a
 JOIN dim_estacao AS e USING (id_estacao)
 ORDER BY a.razao DESC
 LIMIT 5)
UNION ALL
(SELECT 'abaixo', e.codigo, a.mes, round(a.total_mm, 1),
        round(a.climatologia_mm, 1), round(a.razao, 2), a.classe
 FROM vw_anomalia_mensal_estacao AS a
 JOIN dim_estacao AS e USING (id_estacao)
 ORDER BY a.razao ASC
 LIMIT 5);


-- 9. Controle de qualidade (#48): quantos meses de estação em cada situação
SELECT situacao, count(*) AS meses
FROM vw_qc_anomalia_estacao
GROUP BY situacao
ORDER BY meses DESC;

-- 10. Controle de qualidade (#48): lista de todos os suspeitos, para revisão
SELECT q.mes,
       e.codigo,
       mu.nome                     AS municipio,
       round(a.total_mm, 1)        AS total_mm,
       round(a.climatologia_mm, 1) AS climatologia_mm,
       round(q.razao, 2)           AS razao,
       round(q.mediana_outras::numeric, 2) AS mediana_outras,
       q.n_outras,
       q.situacao,
       a.classe
FROM vw_qc_anomalia_estacao AS q
JOIN vw_anomalia_mensal_estacao AS a USING (id_estacao, mes)
JOIN dim_estacao   AS e  USING (id_estacao)
JOIN dim_municipio AS mu USING (id_municipio)
WHERE q.suspeito
ORDER BY q.mes, e.codigo;


-- 11. Anomalia regional (#58): linhas por nível e período coberto
SELECT nivel,
       count(*)               AS linhas,
       count(DISTINCT regiao) AS regioes,
       min(mes)               AS primeiro_mes,
       max(mes)               AS ultimo_mes
FROM vw_anomalia_mensal_regiao
GROUP BY nivel
ORDER BY nivel;

-- 12. Anomalia regional (#58): a média das razões por região e mês do calendário fica perto de 1, mas não exatamente,
--     porque a composição muda de um ano para outro e os suspeitos ficam de fora
SELECT nivel,
       round(min(media_razao)::numeric, 3) AS menor_media,
       round(max(media_razao)::numeric, 3) AS maior_media
FROM (
    SELECT nivel, regiao, mes_do_ano, avg(razao) AS media_razao
    FROM vw_anomalia_mensal_regiao
    GROUP BY nivel, regiao, mes_do_ano
) AS por_regiao_mes
GROUP BY nivel
ORDER BY nivel;

-- 13. Anomalia regional (#58): conferência manual da Norte em mar/2021 (Nova Venécia suspeita)
SELECT e.codigo, round(a.razao, 2) AS razao, q.suspeito
FROM vw_anomalia_mensal_estacao AS a
JOIN vw_qc_anomalia_estacao     AS q  USING (id_estacao, mes)
JOIN dim_estacao                AS e  USING (id_estacao)
JOIN dim_municipio              AS mu USING (id_municipio)
JOIN dim_microrregiao           AS mi USING (id_microrregiao)
JOIN dim_macrorregiao           AS ma USING (id_macrorregiao)
WHERE ma.nome = 'Norte' AND a.mes = '2021-03-01'
ORDER BY e.codigo;

SELECT regiao, round(razao::numeric, 2) AS razao, round(chuva_mm::numeric, 1) AS chuva_mm,
       round(climatologia_mm::numeric, 1) AS climatologia_mm, n_estacoes
FROM vw_anomalia_mensal_regiao
WHERE regiao = 'Norte' AND mes = '2021-03-01';

-- 14. Anomalia regional (#58): o estado mês a mês em 2015 (seca) e em 2026 (ano incompleto, até outubro)
SELECT mes,
       round(chuva_mm::numeric, 1)           AS chuva_mm,
       round(climatologia_mm::numeric, 1)    AS climatologia_mm,
       round(acumulado_mm::numeric, 0)       AS acumulado_mm,
       round(acumulado_medio_mm::numeric, 0) AS acumulado_medio_mm,
       round((100 * (razao_acumulada - 1))::numeric, 0) AS anomalia_acumulada_pct,
       n_meses_acumulado
FROM vw_anomalia_mensal_regiao
WHERE nivel = 'estado' AND ano IN (2015, 2026)
ORDER BY mes;

-- 15. Índices do El Niño e da La Niña (#97): os trimestres carregados e alguns valores conferidos com as
--     tabelas do CPC (ERSSTv6, consultadas em 14/12/2026), que mostram uma casa decimal.
--     Esperado: 922 trimestres de cada índice, de jan/1950 a out/2026 (mês central).
--     Tabelas: RONI NDJ 2015 = 2,3; DJF 2016 = 2,1; NDJ 2016 = -0,9; NDJ 2019 = 0,2; NDJ 2024 = -1,0; SON 2026 = 2,2.
--              ONI  NDJ 2015 = 2,6; NDJ 2016 = -0,4; NDJ 2019 = 0,8; NDJ 2024 = -0,4; SON 2026 = 2,7.
--     O arquivo tem duas casas, e a tabela é arredondada do valor completo: um valor que termina em 5 na
--     segunda casa (ex.: -1,05) pode ir para qualquer lado na tabela.
SELECT i.codigo, count(*) AS trimestres, min(f.mes_central) AS primeiro, max(f.mes_central) AS ultimo
FROM f_indice_climatico AS f
JOIN dim_indice AS i USING (id_indice)
GROUP BY i.codigo
ORDER BY i.codigo;

SELECT i.codigo, f.trimestre, extract(year FROM f.mes_central)::int AS ano_cpc,
       f.valor, round(f.valor, 1) AS uma_casa
FROM f_indice_climatico AS f
JOIN dim_indice AS i USING (id_indice)
WHERE (f.trimestre, f.mes_central) IN (('NDJ', DATE '2015-12-01'), ('DJF', DATE '2016-01-01'),
                                       ('NDJ', DATE '2016-12-01'), ('NDJ', DATE '2019-12-01'),
                                       ('NDJ', DATE '2024-12-01'), ('SON', DATE '2026-10-01'))
ORDER BY i.codigo DESC, f.mes_central;

-- 16. Fases do El Niño e da La Niña (#98): episódios desde 2006, por índice.
--     Conferido em 15/12/2026 com uma implementação independente em Python (mesmos 16 episódios no RONI e 15 no
--     ONI) e com as cores da tabela do RONI no site do CPC. Diferença conhecida: a La Niña de 2024/25 começa em MJJ
--     2024 aqui (RONI -0,45 arredondado para -0,5) e em JJA 2024 na tabela (-0,4).
SELECT indice, fase,
       to_char(inicio_episodio, 'MM/YYYY') AS inicio,
       to_char(fim_episodio, 'MM/YYYY')    AS fim,
       count(*)                            AS trimestres,
       max(abs(valor_1casa))               AS pico
FROM vw_fase_enso
WHERE fase <> 'Neutro'
  AND fim_episodio >= DATE '2006-01-01'
GROUP BY indice, fase, inicio_episodio, fim_episodio
ORDER BY indice DESC, inicio_episodio;

-- 17. Chuva por período (#98): períodos completos por região, e o verão de 2016 do estado conferido com a soma
--     dos meses da vw_anomalia_mensal_regiao (as duas linhas devem ser iguais).
SELECT nivel, regiao, periodo,
       count(*) FILTER (WHERE anomalia_pct IS NOT NULL)      AS completos,
       count(*)                                              AS total,
       min(rotulo) FILTER (WHERE anomalia_pct IS NOT NULL)   AS primeiro,
       max(rotulo) FILTER (WHERE anomalia_pct IS NOT NULL)   AS ultimo
FROM vw_chuva_periodo_regiao
GROUP BY nivel, regiao, periodo
ORDER BY nivel DESC, regiao, periodo;

SELECT 'view' AS origem,
       round(chuva_mm::numeric, 1) AS chuva_mm, round(climatologia_mm::numeric, 1) AS media_mm,
       round(anomalia_pct::numeric, 1) AS anomalia_pct
FROM vw_chuva_periodo_regiao
WHERE nivel = 'estado' AND periodo = 'verão' AND ano = 2016
UNION ALL
SELECT 'soma dos meses',
       round(sum(chuva_mm)::numeric, 1), round(sum(climatologia_mm)::numeric, 1),
       round((100 * (sum(chuva_mm) / sum(climatologia_mm) - 1))::numeric, 1)
FROM vw_anomalia_mensal_regiao
WHERE nivel = 'estado' AND mes BETWEEN DATE '2016-01-01' AND DATE '2016-03-01';

-- 18. Chuva diária e índices de extremos (#99), conferidos em 16/12/2026.
--     Esperado: 74.898 dias-estação, 63.772 com todas as horas (série até 30/11/2026, conferida em 17/12/2026; o último dia fica com 21 horas, pela borda do UTC); Nova Venécia (A623) com o verão de 2021 inválido
--     (março suspeito, zero falso, ADR 0006); Vitória (A612) na primavera de 2019 com CDD de 15 dias (8 a 22/12,
--     encerrado por uma falha em 23/12, conferido à mão) e Rx1day de 200,6 mm (13/11/2019).
SELECT count(*) AS dias_estacao, count(*) FILTER (WHERE completo) AS dias_completos
FROM vw_chuva_diaria_estacao;

SELECT codigo, periodo, rotulo, dias_validos, dias_em_falha, meses_com_falha, valido,
       round(rx1day_mm::numeric, 1) AS rx1day_mm, cdd_dias
FROM vw_extremos_periodo_estacao
WHERE (codigo = 'A623' AND periodo = 'verão' AND ano = 2021)
   OR (codigo = 'A612' AND periodo = 'primavera' AND ano = 2019)
ORDER BY codigo;

