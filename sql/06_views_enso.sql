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
