{#
    Chuva mensal por estação, no horário de Vitória (ADR 0004): total, horas com registro, horas do mês
    pelo calendário (considera o horário de verão), completude e classe.

    Materializada como TABELA, a exceção da camada intermediária: substitui a view materializada
    vw_chuva_mensal_estacao. Agregar as ~3,6 milhões de medições horárias uma vez por dbt build, em vez de
    a cada leitura, é o que mantém rápidos os quatro modelos que dependem dela.
    As horas dos zeros suspeitos contam como sem registro (ADR 0006, revisão de 31/12/2026).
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
        sum(m.valor) filter (where s.id_estacao is null)   as total_mm,
        count(m.valor) filter (where s.id_estacao is null) as horas_com_registro
    from {{ ref('stg_ambiental__medicoes') }} as m
    join {{ ref('stg_ambiental__variaveis') }} as v using (id_variavel)
    left join {{ ref('stg_ambiental__trechos_suspeitos') }} as s
           on s.id_estacao = m.id_estacao
          and m.data_hora_utc between s.inicio_utc and s.fim_utc
    where v.codigo_variavel = 'precipitacao'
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
    total_mm,
    horas_com_registro,
    horas_do_mes,
    completude,
    case
        when completude < 0.75 then 'excluído'
        when completude < 0.90 then 'válido, baixa confiança'
        else 'válido'
    end as classe
from com_completude
