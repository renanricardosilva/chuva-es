-- BigQuery: a chuva de cada novembro, célula a célula, para explicar novembro de 2026 (#149).
-- Salvar o resultado em data/raw/merge/merge_novembros.csv (lido por notebooks/06-merge-contra-estacoes.ipynb).
SELECT EXTRACT(YEAR FROM data) AS ano, id_celula,
       SUM(chuva_mm) AS chuva_mm, COUNT(*) AS dias, SUM(estacoes) AS estacoes
FROM `chuva-es-lab.fontes.merge_diario`
WHERE EXTRACT(MONTH FROM data) = 11
GROUP BY ano, id_celula
ORDER BY ano, id_celula;
