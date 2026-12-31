-- Views da análise da chuva com o El Niño e a La Niña (ADR 0008).
-- Rodar depois do 04_views.sql e do 05_views_espaciais.sql: o 04 recria a base mensal com CASCADE e apaga as
-- views que dependem dela, inclusive as deste arquivo.

SET client_encoding = 'UTF8';

-- Chuva diária por estação, no horário de Vitória (materializada, como a mensal do 04; ADR 0008 e #99).
-- O dia é o civil de Vitória: até 2019, com o horário de verão, há dias de 23 e de 25 horas, e a completude usa as
-- horas daquele dia. Materializada porque a soma das 3,6 milhões de horas leva cerca de 3 s, e os índices de
-- extremos e o notebook 03 a consultam muitas vezes. O etl/load_measurements.py faz o REFRESH e o ANALYZE.
-- Recriada aqui com CASCADE, o que apaga as views de extremos abaixo, recriadas em seguida.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_matviews WHERE matviewname = 'vw_chuva_diaria_estacao') THEN
        DROP MATERIALIZED VIEW vw_chuva_diaria_estacao CASCADE;
    END IF;
END $$;

CREATE MATERIALIZED VIEW vw_chuva_diaria_estacao AS
-- As horas dos zeros suspeitos (03b_trechos_suspeitos.sql) contam como sem registro (ADR 0006, revisão de 31/12/2026)
WITH suspeitos AS (
    SELECT e.id_estacao, t.inicio_utc, t.fim_utc
    FROM trecho_suspeito AS t
    JOIN dim_fonte   AS f ON f.sigla = t.sigla_fonte
    JOIN dim_estacao AS e ON e.id_fonte = f.id_fonte AND e.codigo = t.codigo_estacao
),
diaria AS (
    SELECT m.id_estacao,
           (m.data_hora_utc AT TIME ZONE 'America/Sao_Paulo')::date AS dia,
           sum(m.valor) FILTER (WHERE s.id_estacao IS NULL)   AS chuva_mm,
           count(m.valor) FILTER (WHERE s.id_estacao IS NULL) AS horas_com_registro
    FROM f_medicao AS m
    JOIN dim_variavel AS v USING (id_variavel)
    LEFT JOIN suspeitos AS s ON s.id_estacao = m.id_estacao AND m.data_hora_utc BETWEEN s.inicio_utc AND s.fim_utc
    WHERE v.codigo = 'precipitacao'
    GROUP BY m.id_estacao, dia
),
com_horas_do_dia AS (
    SELECT d.*,
           (extract(epoch FROM (((dia + 1)::timestamp AT TIME ZONE 'America/Sao_Paulo')
                              - (dia::timestamp       AT TIME ZONE 'America/Sao_Paulo'))) / 3600)::int AS horas_do_dia
    FROM diaria AS d
)
SELECT id_estacao,
       dia,
       chuva_mm,
       horas_com_registro,
       horas_do_dia,
       horas_com_registro = horas_do_dia AS completo
FROM com_horas_do_dia;

CREATE UNIQUE INDEX idx_chuva_diaria_estacao ON vw_chuva_diaria_estacao (id_estacao, dia);
ANALYZE vw_chuva_diaria_estacao;

COMMENT ON MATERIALIZED VIEW vw_chuva_diaria_estacao IS
    'Chuva diária por estação no dia civil de Vitória (ADR 0008). horas_do_dia considera o horário de verão (23 ou 25 horas até 2019); completo = todas as horas do dia com registro, a regra dos índices de extremos (#99). Materializada: o etl/load_measurements.py faz o REFRESH e o ANALYZE depois de cada carga.';

-- Fase de cada trimestre móvel, por índice (RONI e ONI), conforme a decisão 2 da ADR 0008.
-- Episódio oficial: pelo menos 5 trimestres móveis seguidos com o valor em +0,5 °C ou mais (El Niño) ou em
-- -0,5 °C ou menos (La Niña). Como nas tabelas do CPC, o valor é arredondado a uma casa antes da comparação.
-- O arquivo do CPC tem duas casas, e a tabela é arredondada do valor completo: um valor terminado em 5 na segunda
-- casa pode cair para o outro lado. Na série desde 2005, isso só acontece no RONI de MJJ 2024 (-0,45): aqui ele
-- vira -0,5 e a La Niña de 2024/25 começa um trimestre antes da tabela do CPC (-0,4), sem efeito na primavera
-- (OND) nem no verão (JFM).
-- Um episódio em curso com menos de 5 trimestres aparece como neutro até completar os 5.
CREATE OR REPLACE VIEW vw_fase_enso AS
WITH sinal AS (
    SELECT i.codigo AS indice,
           f.id_indice,
           f.mes_central,
           f.trimestre,
           f.valor,
           round(f.valor, 1) AS valor_1casa,
           CASE WHEN round(f.valor, 1) >=  0.5 THEN  1
                WHEN round(f.valor, 1) <= -0.5 THEN -1
                ELSE 0
           END AS sinal
    FROM f_indice_climatico AS f
    JOIN dim_indice AS i USING (id_indice)
),
ilhas AS (
    -- trimestres seguidos com o mesmo sinal formam uma "ilha". Dentro de uma ilha, a numeração geral e a
    -- numeração dentro do sinal crescem juntas, e a diferença entre elas fica constante: ela identifica a ilha.
    -- A técnica supõe a série sem buracos, como a do CPC (um valor por mês central).
    SELECT s.*,
           row_number() OVER (PARTITION BY id_indice ORDER BY mes_central)
         - row_number() OVER (PARTITION BY id_indice, sinal ORDER BY mes_central) AS ilha
    FROM sinal AS s
),
tamanho AS (
    SELECT il.*,
           count(*)         OVER (PARTITION BY id_indice, sinal, ilha) AS n_trimestres,
           min(mes_central) OVER (PARTITION BY id_indice, sinal, ilha) AS inicio,
           max(mes_central) OVER (PARTITION BY id_indice, sinal, ilha) AS fim
    FROM ilhas AS il
)
SELECT indice,
       mes_central,
       trimestre,
       valor,
       valor_1casa,
       CASE WHEN sinal =  1 AND n_trimestres >= 5 THEN 'El Niño'
            WHEN sinal = -1 AND n_trimestres >= 5 THEN 'La Niña'
            ELSE 'Neutro'
       END AS fase,
       CASE WHEN sinal <> 0 AND n_trimestres >= 5 THEN inicio END AS inicio_episodio,
       CASE WHEN sinal <> 0 AND n_trimestres >= 5 THEN fim    END AS fim_episodio
FROM tamanho;

COMMENT ON VIEW vw_fase_enso IS
    'Fase do El Niño e da La Niña em cada trimestre móvel, por índice (ADR 0008): El Niño ou La Niña quando o trimestre faz parte de um episódio oficial (pelo menos 5 trimestres seguidos com o valor, em uma casa, em +0,5 °C ou mais ou em -0,5 °C ou menos); neutro nos demais. mes_central segue f_indice_climatico (DJF 2016 = 2016-01-01).';

-- Chuva por período, por estado e macrorregião (ADR 0008, decisões 3 e 4), com a fase de cada período:
--   primavera       = outubro a dezembro do ano, comparada com o trimestre OND do mesmo ano (mês central: nov);
--   verão           = janeiro a março do ano, comparado com o trimestre JFM do mesmo ano (mês central: fev);
--   ano hidrológico = outubro de um ano a setembro do seguinte (rótulo "2015/16"), sem fase: serve à visão dos
--                     ciclos de seca e de chuva ao longo da série.
-- Parte da série mensal regional da ADR 0006 (chuva_mm = razão média das estações × climatologia regional), para
-- que a falha de uma estação não pareça seca. Um período só tem valor com todos os seus meses: incompleto, a
-- chuva, a média e a anomalia ficam vazias, e n_meses mostra quantos meses havia.
-- As colunas calculadas saem como double precision, como na vw_anomalia_mensal_regiao (limite do Power BI).
CREATE OR REPLACE VIEW vw_chuva_periodo_regiao AS
WITH mensal AS (
    SELECT nivel, regiao, mes, mes_do_ano, chuva_mm, climatologia_mm
    FROM vw_anomalia_mensal_regiao
),
periodo AS (
    SELECT m.*, 'primavera'::text AS periodo, extract(year FROM m.mes)::int AS ano, 3 AS meses_esperados
    FROM mensal AS m
    WHERE m.mes_do_ano IN (10, 11, 12)
    UNION ALL
    SELECT m.*, 'verão'::text, extract(year FROM m.mes)::int, 3
    FROM mensal AS m
    WHERE m.mes_do_ano IN (1, 2, 3)
    UNION ALL
    -- o ano hidrológico começa em outubro: de janeiro a setembro, o mês pertence ao ano que começou no ano anterior
    SELECT m.*, 'ano hidrológico'::text,
           extract(year FROM m.mes)::int - CASE WHEN m.mes_do_ano < 10 THEN 1 ELSE 0 END, 12
    FROM mensal AS m
),
agregado AS (
    SELECT nivel, regiao, periodo, ano, meses_esperados,
           count(*)             AS n_meses,
           sum(chuva_mm)        AS chuva_mm,
           sum(climatologia_mm) AS climatologia_mm
    FROM periodo
    GROUP BY nivel, regiao, periodo, ano, meses_esperados
)
SELECT a.nivel,
       a.regiao,
       a.periodo,
       a.ano,
       CASE WHEN a.periodo = 'ano hidrológico'
            THEN a.ano::text || '/' || right((a.ano + 1)::text, 2)
            ELSE a.ano::text
       END                                                                         AS rotulo,
       a.n_meses,
       CASE WHEN a.n_meses = a.meses_esperados THEN a.chuva_mm END::double precision        AS chuva_mm,
       CASE WHEN a.n_meses = a.meses_esperados THEN a.climatologia_mm END::double precision AS climatologia_mm,
       CASE WHEN a.n_meses = a.meses_esperados
            THEN 100 * (a.chuva_mm / NULLIF(a.climatologia_mm, 0) - 1)
       END::double precision                                                       AS anomalia_pct,
       r.valor::double precision AS roni,
       r.fase                    AS fase_roni,
       o.valor::double precision AS oni,
       o.fase                    AS fase_oni
FROM agregado AS a
LEFT JOIN vw_fase_enso AS r
       ON r.indice = 'RONI'
      AND a.periodo <> 'ano hidrológico'
      AND r.mes_central = make_date(a.ano, CASE WHEN a.periodo = 'primavera' THEN 11 ELSE 2 END, 1)
LEFT JOIN vw_fase_enso AS o
       ON o.indice = 'ONI'
      AND a.periodo <> 'ano hidrológico'
      AND o.mes_central = make_date(a.ano, CASE WHEN a.periodo = 'primavera' THEN 11 ELSE 2 END, 1);

COMMENT ON VIEW vw_chuva_periodo_regiao IS
    'Chuva do estado e das macrorregiões por período (ADR 0008): primavera (out a dez), verão (jan a mar) e ano hidrológico (out a set, rótulo 2015/16). Soma da série mensal regional (ADR 0006); só tem valor com todos os meses (n_meses mostra quantos havia). anomalia_pct = chuva sobre a média dos mesmos meses, em % (0 = igual à média). Primavera e verão trazem o RONI e o ONI do trimestre correspondente (OND e JFM) e a fase de cada um (vw_fase_enso).';


-- Índices de extremos por estação e período (ADR 0008, decisão 5; regras decididas pelo PO na #99, em 16/12/2026):
--   * dia válido: todas as horas do dia com registro e fora de um mês suspeito do controle de qualidade (#48);
--     uma estação automática costuma falhar justamente nos temporais, então um dia incompleto tende a subestimar
--     a chuva forte;
--   * período válido (regras do ClimDex): nenhum mês com mais de 3 dias em falha e, no ano hidrológico, no máximo
--     15 dias em falha no total; um dia que não está na série (estação parada) também é falha;
--   * Rx1day = maior chuva em um dia; R20mm e R50mm = dias com 20 mm ou mais e com 50 mm ou mais;
--   * CDD = maior sequência de dias secos (menos de 1 mm) dentro do período. Um dia em falha encerra a sequência,
--     como no ClimDex: o CDD só pode sair menor do que o real, nunca inventar uma estiagem.
-- Período inválido: os índices ficam vazios, e as colunas de dias mostram o porquê.
CREATE OR REPLACE VIEW vw_extremos_periodo_estacao AS
WITH dia_valido AS (
    SELECT d.id_estacao, d.dia, d.chuva_mm
    FROM vw_chuva_diaria_estacao AS d
    LEFT JOIN vw_qc_anomalia_estacao AS q
           ON q.id_estacao = d.id_estacao
          AND q.mes = date_trunc('month', d.dia)::date
    WHERE d.completo
      AND NOT coalesce(q.suspeito, false)
),
dia_periodo AS (
    SELECT v.*, 'primavera'::text AS periodo, extract(year FROM v.dia)::int AS ano
    FROM dia_valido AS v
    WHERE extract(month FROM v.dia) IN (10, 11, 12)
    UNION ALL
    SELECT v.*, 'verão'::text, extract(year FROM v.dia)::int
    FROM dia_valido AS v
    WHERE extract(month FROM v.dia) IN (1, 2, 3)
    UNION ALL
    -- o ano hidrológico começa em outubro: de janeiro a setembro, o dia pertence ao ano que começou no ano anterior
    SELECT v.*, 'ano hidrológico'::text,
           extract(year FROM v.dia)::int - CASE WHEN extract(month FROM v.dia) < 10 THEN 1 ELSE 0 END
    FROM dia_valido AS v
),
por_mes AS (
    SELECT id_estacao, periodo, ano, date_trunc('month', dia)::date AS mes, count(*) AS dias_validos
    FROM dia_periodo
    GROUP BY id_estacao, periodo, ano, mes
),
por_periodo AS (
    -- um mês sem nenhum dia válido não aparece em por_mes e, portanto, também não conta como mês aceito
    SELECT id_estacao, periodo, ano,
           sum(dias_validos) AS dias_validos,
           count(*) FILTER (WHERE ((mes + interval '1 month')::date - mes) - dias_validos <= 3) AS meses_aceitos
    FROM por_mes
    GROUP BY id_estacao, periodo, ano
),
indices AS (
    SELECT id_estacao, periodo, ano,
           max(chuva_mm)                           AS rx1day_mm,
           count(*) FILTER (WHERE chuva_mm >= 20) AS r20mm_dias,
           count(*) FILTER (WHERE chuva_mm >= 50) AS r50mm_dias
    FROM dia_periodo
    GROUP BY id_estacao, periodo, ano
),
secos AS (
    -- técnica das ilhas sobre as datas: em dias secos seguidos, a data e a numeração crescem juntas, e a data menos
    -- a numeração fica constante. Um dia de chuva ou em falha fica fora daqui e cria um salto: começa outra ilha.
    SELECT id_estacao, periodo, ano,
           dia - (row_number() OVER (PARTITION BY id_estacao, periodo, ano ORDER BY dia))::int AS ilha
    FROM dia_periodo
    WHERE chuva_mm < 1
),
cdd AS (
    SELECT id_estacao, periodo, ano, max(n) AS cdd_dias
    FROM (SELECT id_estacao, periodo, ano, ilha, count(*) AS n
          FROM secos
          GROUP BY id_estacao, periodo, ano, ilha) AS s
    GROUP BY id_estacao, periodo, ano
),
periodo AS (
    SELECT p.*,
           CASE WHEN p.periodo = 'ano hidrológico' THEN 12 ELSE 3 END                    AS meses_esperados,
           make_date(p.ano, CASE WHEN p.periodo = 'verão' THEN 1 ELSE 10 END, 1)          AS inicio
    FROM por_periodo AS p
),
com_dias AS (
    SELECT p.*,
           (p.inicio + make_interval(months => p.meses_esperados))::date - p.inicio AS dias_periodo
    FROM periodo AS p
),
com_validade AS (
    SELECT c.*,
           c.dias_periodo - c.dias_validos AS dias_em_falha,
           c.meses_aceitos = c.meses_esperados
               AND (c.periodo <> 'ano hidrológico' OR c.dias_periodo - c.dias_validos <= 15) AS valido
    FROM com_dias AS c
)
SELECT v.id_estacao,
       e.codigo,
       e.nome,
       ma.nome                                                         AS macrorregiao,
       v.periodo,
       v.ano,
       CASE WHEN v.periodo = 'ano hidrológico'
            THEN v.ano::text || '/' || right((v.ano + 1)::text, 2)
            ELSE v.ano::text
       END                                                             AS rotulo,
       v.dias_periodo,
       v.dias_validos,
       v.dias_em_falha,
       v.meses_esperados - v.meses_aceitos                             AS meses_com_falha,
       v.valido,
       CASE WHEN v.valido THEN i.rx1day_mm END::double precision       AS rx1day_mm,
       CASE WHEN v.valido THEN i.r20mm_dias END                        AS r20mm_dias,
       CASE WHEN v.valido THEN i.r50mm_dias END                        AS r50mm_dias,
       CASE WHEN v.valido THEN coalesce(c.cdd_dias, 0) END             AS cdd_dias
FROM com_validade AS v
JOIN indices                AS i  USING (id_estacao, periodo, ano)
LEFT JOIN cdd               AS c  USING (id_estacao, periodo, ano)
JOIN dim_estacao            AS e  ON e.id_estacao = v.id_estacao
JOIN dim_municipio          AS mu ON mu.id_municipio = e.id_municipio
JOIN dim_microrregiao       AS mi ON mi.id_microrregiao = mu.id_microrregiao
JOIN dim_macrorregiao       AS ma ON ma.id_macrorregiao = mi.id_macrorregiao;

COMMENT ON VIEW vw_extremos_periodo_estacao IS
    'Índices de extremos (ETCCDI) por estação na primavera (out a dez), no verão (jan a mar) e no ano hidrológico (out a set), ADR 0008 e #99. Dia válido: todas as horas com registro e fora de mês suspeito (#48). Período válido: nenhum mês com mais de 3 dias em falha e, no ano hidrológico, no máximo 15 no total. rx1day_mm = maior chuva em um dia; r20mm_dias e r50mm_dias = dias com 20 e 50 mm ou mais; cdd_dias = maior sequência de dias com menos de 1 mm dentro do período, encerrada por um dia em falha. Período inválido: índices vazios.';

-- Índices de extremos por região: a macrorregião é a média das suas estações válidas no período; o estado é a
-- média das macrorregiões (como na ADR 0005), com todas menos uma. n_estacoes e n_macrorregioes mostram quantas
-- entraram. Rx1day regional = maior chuva diária típica de uma estação da região, e não o recorde da região.
CREATE OR REPLACE VIEW vw_extremos_periodo_regiao AS
WITH macro AS (
    SELECT 'macrorregião'::text AS nivel,
           macrorregiao         AS regiao,
           periodo, ano, rotulo,
           count(*)             AS n_estacoes,
           NULL::bigint         AS n_macrorregioes,
           avg(rx1day_mm)       AS rx1day_mm,
           avg(r20mm_dias)      AS r20mm_dias,
           avg(r50mm_dias)      AS r50mm_dias,
           avg(cdd_dias)        AS cdd_dias
    FROM vw_extremos_periodo_estacao
    WHERE valido
    GROUP BY macrorregiao, periodo, ano, rotulo
),
estado AS (
    SELECT 'estado'::text, 'Espírito Santo'::text, m.periodo, m.ano, m.rotulo,
           sum(m.n_estacoes)::bigint, count(*),
           avg(m.rx1day_mm), avg(m.r20mm_dias), avg(m.r50mm_dias), avg(m.cdd_dias)
    FROM macro AS m
    CROSS JOIN (SELECT count(*) AS total FROM dim_macrorregiao) AS n
    GROUP BY m.periodo, m.ano, m.rotulo, n.total
    HAVING count(*) >= n.total - 1
)
SELECT nivel, regiao, periodo, ano, rotulo, n_estacoes, n_macrorregioes,
       rx1day_mm::double precision  AS rx1day_mm,
       r20mm_dias::double precision AS r20mm_dias,
       r50mm_dias::double precision AS r50mm_dias,
       cdd_dias::double precision   AS cdd_dias
FROM (SELECT * FROM macro
      UNION ALL
      SELECT * FROM estado) AS t;

COMMENT ON VIEW vw_extremos_periodo_regiao IS
    'Índices de extremos do estado e das macrorregiões por período (ADR 0008, #99): macrorregião = média das estações válidas; estado = média das macrorregiões, com todas menos uma (n_macrorregioes). Rx1day regional = maior chuva diária típica de uma estação da região. Junta-se à vw_chuva_periodo_regiao por nivel, regiao, periodo e ano.';

