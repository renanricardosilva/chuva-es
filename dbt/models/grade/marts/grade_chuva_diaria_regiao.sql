{#
    A chuva do dia em cada território: a média das células que o cobrem, cada uma com o peso da área coberta
    (ADR 0010, revisão de 29/12/2026).
#}
{% if target.type == 'bigquery' %}
{{ config(partition_by={'field': 'data', 'data_type': 'date', 'granularity': 'month'}, cluster_by=['nivel', 'regiao']) }}
{% endif %}
select
    d.data,
    c.nivel,
    c.regiao,
    c.id_municipio,
    sum(d.chuva_mm * c.area_km2) / sum(c.area_km2) as chuva_mm,
    sum(case when d.n_pluviometros > 0 then c.area_km2 else 0 end) / sum(c.area_km2) as fracao_com_pluviometro
from {{ ref('stg_merge__diario') }} as d
join {{ ref('int_grade_celulas_regiao') }} as c on c.id_celula = d.id_celula
group by d.data, c.nivel, c.regiao, c.id_municipio
