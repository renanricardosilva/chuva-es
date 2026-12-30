{#
    A chuva do mês em cada território. O mês só está fechado quando o último dia dele já chegou e faltam no
    máximo 10% dos dias (janeiro de 1998 não tem o dia 1º, porque a série do INPE começa no dia 2).
#}
with mensal as (
    select
        nivel,
        regiao,
        id_municipio,
        cast({{ dbt.date_trunc('month', 'data') }} as date) as mes,
        sum(chuva_mm)               as chuva_mm,
        avg(fracao_com_pluviometro) as fracao_com_pluviometro,
        count(*)                    as n_dias
    from {{ ref('grade_chuva_diaria_regiao') }}
    group by nivel, regiao, id_municipio, cast({{ dbt.date_trunc('month', 'data') }} as date)
),

ultimo as (
    select max(data) as ultimo_dia from {{ ref('grade_chuva_diaria_regiao') }}
),

com_calendario as (
    select
        m.*,
        cast(extract(year from m.mes) as {{ dbt.type_int() }})  as ano,
        cast(extract(month from m.mes) as {{ dbt.type_int() }}) as mes_do_ano,
        cast({{ dbt.last_day('m.mes', 'month') }} as date)      as fim_do_mes,
        u.ultimo_dia
    from mensal as m
    cross join ultimo as u
)

select
    nivel, regiao, id_municipio, mes, ano, mes_do_ano, chuva_mm, fracao_com_pluviometro, n_dias,
    cast(extract(day from fim_do_mes) as {{ dbt.type_int() }}) as dias_do_mes,
    fim_do_mes <= ultimo_dia
        and n_dias >= 0.9 * extract(day from fim_do_mes)       as mes_fechado
from com_calendario
