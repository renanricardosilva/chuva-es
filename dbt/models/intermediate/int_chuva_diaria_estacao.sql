{#
    Chuva diária por estação, no dia civil de Vitória (ADR 0004 e ADR 0008), com as horas que o dia tem de fato
    (23 ou 25 nas mudanças do horário de verão, até 2019). completo = todas as horas com registro, a regra dos
    índices de extremos. Tabela, pelo mesmo motivo da chuva mensal: substitui a view materializada
    vw_chuva_diaria_estacao e agrega as medições horárias uma vez por dbt build.
    As horas dos zeros suspeitos contam como sem registro (ADR 0006, revisão de 31/12/2026).
#}
{{
    config(
        materialized='table',
        indexes=[{'columns': ['id_estacao', 'dia'], 'unique': True}],
        post_hook='analyze {{ this }}'
    )
}}

with diaria as (
    select
        m.id_estacao,
        m.data_hora_local::date as dia,
        sum(m.valor) filter (where s.id_estacao is null)            as chuva_mm,
        count(m.valor) filter (where s.id_estacao is null)          as horas_com_registro
    from {{ ref('stg_ambiental__medicoes') }} as m
    join {{ ref('stg_ambiental__variaveis') }} as v using (id_variavel)
    left join {{ ref('stg_ambiental__trechos_suspeitos') }} as s
           on s.id_estacao = m.id_estacao
          and m.data_hora_utc between s.inicio_utc and s.fim_utc
    where v.codigo_variavel = 'precipitacao'
    group by m.id_estacao, dia
),

com_horas_do_dia as (
    select
        diaria.*,
        (extract(epoch from (((dia + 1)::timestamp at time zone 'America/Sao_Paulo')
                           - (dia::timestamp at time zone 'America/Sao_Paulo'))) / 3600)::int as horas_do_dia
    from diaria
)

select
    id_estacao,
    dia,
    chuva_mm,
    horas_com_registro,
    horas_do_dia,
    horas_com_registro = horas_do_dia as completo
from com_horas_do_dia
