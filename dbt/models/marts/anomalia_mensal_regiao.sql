{#
    Contrato v1 (ADR 0009): nível × região × mês, com a chuva em mm, a razão e o acumulado do ano (ADR 0006).
    Macrorregião: média das razões das estações válidas e não suspeitas (#48), com mínimo de 1, convertida em mm
    pela climatologia regional. Estado: média em mm das macrorregiões (ADR 0005); com uma ausente, ela entra com
    a anomalia média das outras (revisão de 03/12/2026 da ADR 0006). As colunas calculadas saem como double
    precision, porque o Power BI não lê numeric com tantos dígitos.
#}
with estacao as (
    select
        a.id_estacao, a.mes, a.ano, a.mes_do_ano, a.razao, a.classe,
        r.nome_macrorregiao as macrorregiao
    from {{ ref('int_anomalia_mensal_estacao') }} as a
    join {{ ref('int_qc_anomalia_estacao') }} as q using (id_estacao, mes)
    join {{ ref('int_estacoes_regiao') }} as r using (id_estacao)
    where not q.suspeito
      and a.razao is not null
      and r.id_macrorregiao is not null
),

macro as (
    select
        'macrorregião'::text            as nivel,
        s.macrorregiao                  as regiao,
        s.mes, s.ano, s.mes_do_ano,
        avg(s.razao)                    as razao,
        avg(s.razao) * c.chuva_media_mm as chuva_mm,
        c.chuva_media_mm                as climatologia_mm,
        count(*)                        as n_estacoes,
        count(*) filter (where s.classe = 'válido, baixa confiança') as n_baixa_confianca,
        null::bigint                    as n_macrorregioes
    from estacao as s
    join {{ ref('climatologia_mensal_regiao') }} as c
      on c.nivel = 'macrorregião'
     and c.regiao = s.macrorregiao
     and c.mes_do_ano = s.mes_do_ano
    group by s.macrorregiao, s.mes, s.ano, s.mes_do_ano, c.chuva_media_mm
),

estado as (
    select
        'estado'::text         as nivel,
        'Espírito Santo'::text as regiao,
        m.mes, m.ano, m.mes_do_ano,
        (sum(m.chuva_mm) + avg(m.razao) * (n.total * c.chuva_media_mm - sum(m.climatologia_mm)))
            / n.total / nullif(c.chuva_media_mm, 0)                   as razao,
        (sum(m.chuva_mm) + avg(m.razao) * (n.total * c.chuva_media_mm - sum(m.climatologia_mm)))
            / n.total                                                 as chuva_mm,
        c.chuva_media_mm                                              as climatologia_mm,
        sum(m.n_estacoes)::bigint                                     as n_estacoes,
        sum(m.n_baixa_confianca)::bigint                              as n_baixa_confianca,
        count(*)                                                      as n_macrorregioes
    from macro as m
    cross join (select count(*) as total from {{ ref('stg_ambiental__macrorregioes') }}) as n
    join {{ ref('climatologia_mensal_regiao') }} as c
      on c.nivel = 'estado'
     and c.mes_do_ano = m.mes_do_ano
    group by m.mes, m.ano, m.mes_do_ano, c.chuva_media_mm, n.total
    having count(*) >= n.total - 1
),

mensal as (
    select * from macro
    union all
    select * from estado
)

select
    nivel,
    regiao,
    mes,
    ano,
    mes_do_ano,
    razao::double precision           as razao,
    chuva_mm::double precision        as chuva_mm,
    climatologia_mm::double precision as climatologia_mm,
    n_estacoes,
    n_baixa_confianca,
    (sum(chuva_mm)        over ano_ate_o_mes)::double precision as acumulado_mm,
    (sum(climatologia_mm) over ano_ate_o_mes)::double precision as acumulado_medio_mm,
    count(*)              over ano_ate_o_mes                    as n_meses_acumulado,
    (sum(chuva_mm) over ano_ate_o_mes
        / nullif(sum(climatologia_mm) over ano_ate_o_mes, 0))::double precision as razao_acumulada,
    n_macrorregioes
from mensal
window ano_ate_o_mes as (partition by nivel, regiao, ano order by mes)
