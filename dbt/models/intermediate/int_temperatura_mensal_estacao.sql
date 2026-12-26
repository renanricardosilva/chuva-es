{#
    Temperatura média mensal por estação, no horário de Vitória (ADR 0004): média simples das horas com registro,
    horas do mês pelo calendário, completude e classe. A completude é a da própria temperatura: o pluviômetro e o
    termômetro falham separadamente.

    Materializada como TABELA pelo mesmo motivo da int_chuva_mensal_estacao: agrega as medições horárias uma vez
    por dbt build.
#}
{{
    config(
        materialized='table',
        indexes=[{'columns': ['id_estacao', 'mes'], 'unique': True}],
        post_hook='analyze {{ this }}'
    )
}}

with mensal as (
    select
        m.id_estacao,
        date_trunc('month', m.data_hora_local)::date as mes,
        avg(m.valor)   as temperatura_media_c,
        count(m.valor) as horas_com_registro
    from {{ ref('stg_ambiental__medicoes') }} as m
    join {{ ref('stg_ambiental__variaveis') }} as v using (id_variavel)
    where v.codigo_variavel = 'temperatura_ar'
    group by m.id_estacao, mes
),

com_horas_do_mes as (
    select
        mensal.*,
        (extract(epoch from ((mes::timestamp + interval '1 month') at time zone 'America/Sao_Paulo')
                          - (mes::timestamp at time zone 'America/Sao_Paulo')) / 3600)::int as horas_do_mes
    from mensal
),

com_completude as (
    select
        com_horas_do_mes.*,
        horas_com_registro::numeric / horas_do_mes as completude
    from com_horas_do_mes
)

select
    id_estacao,
    mes,
    temperatura_media_c,
    horas_com_registro,
    horas_do_mes,
    completude,
    case
        when completude < 0.75 then 'excluído'
        when completude < 0.90 then 'válido, baixa confiança'
        else 'válido'
    end as classe
from com_completude
