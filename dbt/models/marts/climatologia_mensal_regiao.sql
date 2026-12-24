-- Contrato v1 (ADR 0009): nível × região × mês do calendário.
-- Regiões: média simples das climatologias das estações da região (ADR 0004).
-- Estado: média simples das climatologias das macrorregiões, só nos meses em que todas têm valor (ADR 0005).
with estacao_regiao as (
    select
        c.*,
        r.nome_microrregiao as microrregiao,
        r.nome_macrorregiao as macrorregiao
    from {{ ref('int_climatologia_mensal_estacao') }} as c
    join {{ ref('int_estacoes_regiao') }} as r using (id_estacao)
    where r.id_macrorregiao is not null
),

macro as (
    select
        macrorregiao        as regiao,
        mes_do_ano,
        avg(chuva_media_mm) as chuva_media_mm,
        count(*)            as n_estacoes,
        min(n_anos)         as n_anos_min,
        max(n_anos)         as n_anos_max,
        min(ano_inicio)     as ano_inicio,
        max(ano_fim)        as ano_fim
    from estacao_regiao
    group by macrorregiao, mes_do_ano
)

select 'macrorregião' as nivel, regiao, mes_do_ano,
       chuva_media_mm, n_estacoes, n_anos_min, n_anos_max, ano_inicio, ano_fim
from macro

union all

select 'microrregião', microrregiao, mes_do_ano,
       avg(chuva_media_mm), count(*), min(n_anos), max(n_anos), min(ano_inicio), max(ano_fim)
from estacao_regiao
group by microrregiao, mes_do_ano

union all

select 'estado', 'Espírito Santo', mes_do_ano,
       avg(chuva_media_mm), sum(n_estacoes)::bigint, min(n_anos_min), max(n_anos_max), min(ano_inicio), max(ano_fim)
from macro
group by mes_do_ano
having count(*) = (select count(*) from {{ ref('stg_ambiental__macrorregioes') }})
