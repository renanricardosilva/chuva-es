-- Buracos na série, entre o primeiro e o último dia. Avisa, mas não barra: o INPE pode atrasar um dia.
{{ config(severity='warn') }}
with dias as (
    select data, lag(data) over (order by data) as anterior
    from (select distinct data from {{ ref('grade_chuva_diaria_regiao') }} where nivel = 'estado') as d
)
select anterior, data
from dias
where {{ dbt.datediff('anterior', 'data', 'day') }} > 1
