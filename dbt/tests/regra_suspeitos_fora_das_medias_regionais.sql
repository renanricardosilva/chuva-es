-- Regra do controle de qualidade (#48): os meses suspeitos ficam fora das médias regionais.
-- O número de estações de cada macrorregião num mês tem de ser o das estações com razão e NÃO suspeitas.
-- Se um suspeito entrasse na média, a contagem da tabela regional seria maior.
{{ config(severity='error') }}

with esperado as (
    select e.nome_macrorregiao as regiao, a.mes, count(*) as n_esperado
    from {{ ref('anomalia_mensal_estacao') }} as a
    join {{ ref('estacoes') }} as e using (id_estacao)
    where not a.suspeito
      and a.razao is not null
      and e.nome_macrorregiao is not null
    group by e.nome_macrorregiao, a.mes
)

select r.regiao, r.mes, r.n_estacoes, x.n_esperado
from {{ ref('anomalia_mensal_regiao') }} as r
left join esperado as x using (regiao, mes)
where r.nivel = 'macrorregião'
  and r.n_estacoes is distinct from x.n_esperado
