{# O normal da grade: a média de 1998 a 2025, todos os anos completos (decisão do PO, ADR 0010, 30/12/2026). #}
select
    nivel,
    regiao,
    id_municipio,
    mes_do_ano,
    avg(chuva_mm)         as chuva_media_mm,
    stddev_samp(chuva_mm) as desvio_padrao_mm,
    count(*)              as n_anos,
    min(ano)              as ano_inicio,
    max(ano)              as ano_fim,
    avg(dias_com_chuva)   as dias_com_chuva_medio
from {{ ref('int_grade_chuva_mensal_regiao') }}
where mes_fechado
  and ano between {{ var('grade_normal_inicio') }} and {{ var('grade_normal_fim') }}
group by nivel, regiao, id_municipio, mes_do_ano
