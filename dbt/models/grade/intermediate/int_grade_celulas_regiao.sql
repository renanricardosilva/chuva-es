{#
    Quais células cobrem cada território, e com quantos km² cada uma: o mesmo desenho para o município, a
    microrregião, a macrorregião e o estado. Com ele, uma fórmula só (a média pela área) serve aos quatro níveis.
#}
with celulas as (
    select
        p.cd_municipio as id_municipio,
        m.nome_municipio,
        m.microrregiao,
        m.macrorregiao,
        p.id_celula,
        p.area_km2
    from {{ ref('pesos_merge_municipio') }} as p
    join {{ ref('regionalizacao_es') }} as m on m.cd_municipio = p.cd_municipio
)

select 'município' as nivel, nome_municipio as regiao, id_municipio, id_celula, area_km2
from celulas

union all
select 'microrregião', microrregiao, cast(null as {{ dbt.type_int() }}), id_celula, sum(area_km2)
from celulas
group by microrregiao, id_celula

union all
select 'macrorregião', macrorregiao, cast(null as {{ dbt.type_int() }}), id_celula, sum(area_km2)
from celulas
group by macrorregiao, id_celula

union all
select 'estado', 'Espírito Santo', cast(null as {{ dbt.type_int() }}), id_celula, sum(area_km2)
from celulas
group by id_celula
