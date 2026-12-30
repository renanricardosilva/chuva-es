-- O estado é a média das macrorregiões pela área, e não a média simples delas (ADR 0010, 29/12/2026).
with area as (
    select regiao, sum(area_km2) as area_km2
    from {{ ref('int_grade_celulas_regiao') }}
    where nivel = 'macrorregião'
    group by regiao
),
soma as (
    select d.data, sum(d.chuva_mm * a.area_km2) / sum(a.area_km2) as chuva_mm
    from {{ ref('grade_chuva_diaria_regiao') }} as d
    join area as a on a.regiao = d.regiao
    where d.nivel = 'macrorregião'
    group by d.data
)
select e.data, e.chuva_mm, s.chuva_mm as pelas_macrorregioes
from {{ ref('grade_chuva_diaria_regiao') }} as e
join soma as s on s.data = e.data
where e.nivel = 'estado'
  and abs(e.chuva_mm - s.chuva_mm) > 0.000001
