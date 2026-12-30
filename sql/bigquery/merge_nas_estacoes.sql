-- BigQuery: a chuva da grade (MERGE) nas 13 estações do INMET, dia a dia, para a validação (#149).
-- Salvar o resultado em data/raw/merge/merge_nas_estacoes.csv (lido por notebooks/06-merge-contra-estacoes.ipynb).
--
-- chuva_mm e estacoes: a célula em que a estação está; chuva_3x3 e estacoes_3x3: ela e as oito em volta.
-- A estação de Vitória fica na divisa de duas células: A612 é a de leste (a usada), e A612b, a de oeste.
WITH estacoes_inmet AS (
  SELECT * FROM UNNEST([
    STRUCT('A612' AS cod, 399196 AS celula), ('A612b', 399195), ('A613', 402196),
    ('A614', 408207), ('A615', 395187), ('A616', 414215), ('A617', 394179),
    ('A622', 390179), ('A623', 415210), ('A631', 419211), ('A632', 407201),
    ('A633', 399187), ('A634', 397192), ('A657', 400188)])
)
SELECT e.cod, m.data,
       MAX(IF(m.id_celula = e.celula, m.chuva_mm, NULL)) AS chuva_mm,
       MAX(IF(m.id_celula = e.celula, m.estacoes, NULL)) AS estacoes,
       ROUND(AVG(m.chuva_mm), 3) AS chuva_3x3,
       SUM(m.estacoes) AS estacoes_3x3
FROM `chuva-es-lab.fontes.merge_diario` AS m
JOIN estacoes_inmet AS e
  ON ABS(DIV(m.id_celula, 1001) - DIV(e.celula, 1001)) <= 1
 AND ABS(MOD(m.id_celula, 1001) - MOD(e.celula, 1001)) <= 1
WHERE m.data >= '2006-10-01'
GROUP BY e.cod, m.data
ORDER BY e.cod, m.data;
