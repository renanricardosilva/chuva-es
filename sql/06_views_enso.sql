-- Views da análise da chuva com o El Niño e a La Niña (ADR 0008).
-- Rodar depois do 04_views.sql e do 05_views_espaciais.sql: o 04 recria a base mensal com CASCADE e apaga as
-- views que dependem dela, inclusive as deste arquivo.

SET client_encoding = 'UTF8';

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
