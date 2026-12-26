-- Contrato (ADR 0009, revisão de 26/12/2026): nível × região × mês do calendário, com a chuva e a temperatura.
-- A chuva vem pronta da climatologia_mensal_regiao. A temperatura segue os mesmos passos:
-- regiões = média simples das estações (ADR 0004); estado = média simples das macrorregiões, só nos meses
-- em que todas têm valor (ADR 0005).
with estacao_regiao as (
    select
        c.*,
        r.nome_microrregiao as microrregiao,
        r.nome_macrorregiao as macrorregiao
    from {{ ref('int_climatologia_temperatura_estacao') }} as c
    join {{ ref('int_estacoes_regiao') }} as r using (id_estacao)
    where r.id_macrorregiao is not null
),

macro as (
    select
        macrorregiao             as regiao,
        mes_do_ano,
        avg(temperatura_media_c) as temperatura_media_c,
        count(*)                 as n_estacoes,
        min(n_anos)              as n_anos_min
    from estacao_regiao
    group by macrorregiao, mes_do_ano
),

temperatura as (
    select 'macrorregião' as nivel, regiao, mes_do_ano, temperatura_media_c, n_estacoes, n_anos_min
    from macro

    union all

    select 'microrregião', microrregiao, mes_do_ano, avg(temperatura_media_c), count(*), min(n_anos)
    from estacao_regiao
    group by microrregiao, mes_do_ano

    union all

    select 'estado', 'Espírito Santo', mes_do_ano, avg(temperatura_media_c), sum(n_estacoes)::bigint, min(n_anos_min)
    from macro
    group by mes_do_ano
    having count(*) = (select count(*) from {{ ref('stg_ambiental__macrorregioes') }})
)

select
    c.nivel,
    c.regiao,
    c.mes_do_ano,
    c.chuva_media_mm,
    t.temperatura_media_c,
    -- critério de Bagnouls e Gaussen: chuva em mm até o dobro da temperatura em °C (nulo sem temperatura)
    c.chuva_media_mm <= 2 * t.temperatura_media_c as mes_seco,
    c.n_estacoes as n_estacoes_chuva,
    t.n_estacoes as n_estacoes_temperatura,
    c.n_anos_min as n_anos_min_chuva,
    t.n_anos_min as n_anos_min_temperatura
from {{ ref('climatologia_mensal_regiao') }} as c
left join temperatura as t using (nivel, regiao, mes_do_ano)
