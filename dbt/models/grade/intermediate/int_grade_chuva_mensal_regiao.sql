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
        max(chuva_mm)               as maior_chuva_dia_mm,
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
    c.nivel, c.regiao, c.id_municipio, c.mes, c.ano, c.mes_do_ano, c.chuva_mm, c.fracao_com_pluviometro, c.n_dias,
    cast(extract(day from c.fim_do_mes) as {{ dbt.type_int() }}) as dias_do_mes,
    c.fim_do_mes <= c.ultimo_dia
        and c.n_dias >= 0.9 * extract(day from c.fim_do_mes)     as mes_fechado,
    d.dias_com_chuva,
    c.maior_chuva_dia_mm
from com_calendario as c
join {{ ref('int_grade_dias_com_chuva') }} as d
  on d.nivel = c.nivel
 and d.regiao = c.regiao
 and d.mes = c.mes
