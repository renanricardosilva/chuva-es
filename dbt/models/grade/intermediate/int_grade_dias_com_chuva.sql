{#
    Dias com chuva em cada mês: 1 mm ou mais, o limite dos índices ETCCDI (ADR 0008).
    A contagem é feita no município. Na região e no estado, é a média dos municípios pela área, e não o número de
    dias em que a média da região passou de 1 mm: quanto maior o território, mais fácil chover em algum canto dele,
    e o estado teria 12 dias por mês, contra menos de 9 nos seus municípios (ADR 0010, #167).
#}
with municipios as (
    select
        p.cd_municipio as id_municipio,
        m.nome_municipio,
        m.microrregiao,
        m.macrorregiao,
        sum(p.area_km2) as area_km2
    from {{ ref('pesos_merge_municipio') }} as p
    join {{ ref('regionalizacao_es') }} as m on m.cd_municipio = p.cd_municipio
    group by p.cd_municipio, m.nome_municipio, m.microrregiao, m.macrorregiao
),

contagem as (
    select
        id_municipio,
        cast({{ dbt.date_trunc('month', 'data') }} as date)              as mes,
        cast(sum(case when chuva_mm >= {{ var('grade_dia_com_chuva_mm') }} then 1 else 0 end) as {{ dbt.type_float() }}) as dias
    from {{ ref('grade_chuva_diaria_regiao') }}
    where nivel = 'município'
    group by id_municipio, cast({{ dbt.date_trunc('month', 'data') }} as date)
),

base as (
    select m.nome_municipio, m.microrregiao, m.macrorregiao, m.area_km2, c.mes, c.dias
    from contagem as c
    join municipios as m on m.id_municipio = c.id_municipio
)

select 'município' as nivel, nome_municipio as regiao, mes, dias as dias_com_chuva
from base

union all
select 'microrregião', microrregiao, mes, sum(dias * area_km2) / sum(area_km2)
from base
group by microrregiao, mes

union all
select 'macrorregião', macrorregiao, mes, sum(dias * area_km2) / sum(area_km2)
from base
group by macrorregiao, mes

union all
select 'estado', 'Espírito Santo', mes, sum(dias * area_km2) / sum(area_km2)
from base
group by mes
