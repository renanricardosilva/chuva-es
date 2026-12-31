-- BigQuery: a chuva prevista pelo ECMWF ao lado da observada (MERGE), para a primeira verificação (#155).
-- Salvar o resultado em data/raw/merge/previsto_e_observado.csv.
--
-- Cada célula de 10 km do MERGE usa o ponto de 0,25° mais próximo da previsão; o território é a média das células
-- pela área, a mesma regra da chuva observada (ADR 0010). O dia previsto e o observado têm a mesma janela.
WITH pontos AS (
  SELECT id_celula, ROUND(latitude * 4) / 4 AS lat, ROUND(longitude * 4) / 4 AS lon
  FROM `chuva-es-lab.fontes.merge_diario`
  WHERE data = '2026-12-01'
),
pesos AS (
  SELECT c.nivel, c.regiao, p.lat, p.lon, SUM(c.area_km2) AS area_km2
  FROM `chuva-es-lab.intermediate.int_grade_celulas_regiao` AS c
  JOIN pontos AS p ON p.id_celula = c.id_celula
  WHERE c.nivel IN ('estado', 'macrorregião', 'município')
  GROUP BY c.nivel, c.regiao, p.lat, p.lon
),
previsto AS (
  SELECT f.rodada, f.modelo, f.prazo_dias, f.data, w.nivel, w.regiao,
         SUM(f.chuva_mm * w.area_km2) / SUM(w.area_km2) AS previsto_mm,
         SUM(f.prob_1mm * w.area_km2) / SUM(w.area_km2) AS prob_1mm,
         SUM(f.prob_10mm * w.area_km2) / SUM(w.area_km2) AS prob_10mm,
         SUM(w.area_km2) AS area_km2
  FROM `chuva-es-lab.fontes.ecmwf_previsao` AS f
  JOIN pesos AS w ON w.lat = f.latitude AND w.lon = f.longitude
  WHERE w.nivel <> 'município' OR f.prazo_dias IN (1, 3, 7)
  GROUP BY f.rodada, f.modelo, f.prazo_dias, f.data, w.nivel, w.regiao
)
SELECT p.rodada, p.modelo, p.prazo_dias, p.data, p.nivel, p.regiao,
       ROUND(p.previsto_mm, 2) AS previsto_mm, ROUND(o.chuva_mm, 2) AS observado_mm,
       ROUND(p.prob_1mm, 1) AS prob_1mm, ROUND(p.prob_10mm, 1) AS prob_10mm, ROUND(p.area_km2, 1) AS area_km2
FROM previsto AS p
JOIN `chuva-es-lab.marts.grade_chuva_diaria_regiao` AS o
  ON o.data = p.data AND o.nivel = p.nivel AND o.regiao = p.regiao
ORDER BY p.nivel, p.regiao, p.modelo, p.prazo_dias, p.data;
