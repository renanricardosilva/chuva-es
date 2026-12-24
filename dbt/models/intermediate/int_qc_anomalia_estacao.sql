-- Controle de qualidade das anomalias por estação (#48): compara a razão de cada estação com a mediana das
-- razões das outras estações do estado no mesmo mês (mínimo de 5), só onde a climatologia é de 50 mm ou mais.
with comparacao as (
    select
        a.id_estacao,
        a.mes,
        a.razao,
        a.climatologia_mm,
        percentile_cont(0.5) within group (order by o.razao) as mediana_outras,
        count(o.razao)                                       as n_outras
    from {{ ref('int_anomalia_mensal_estacao') }} as a
    left join {{ ref('int_anomalia_mensal_estacao') }} as o
           on o.mes = a.mes
          and o.id_estacao <> a.id_estacao
    group by a.id_estacao, a.mes, a.razao, a.climatologia_mm
)

select
    id_estacao,
    mes,
    razao,
    mediana_outras,
    n_outras,
    case
        when n_outras < 5                             then 'sem vizinhas suficientes'
        when climatologia_mm < 50                     then 'não julgado: mês seco'
        when razao < 0.1 and mediana_outras >= 0.5    then 'suspeito: abaixo das vizinhas'
        when razao > 2 and razao > 4 * mediana_outras then 'suspeito: acima das vizinhas'
        else 'consistente'
    end as situacao,
    coalesce(n_outras >= 5
             and climatologia_mm >= 50
             and ((razao < 0.1 and mediana_outras >= 0.5)
                  or (razao > 2 and razao > 4 * mediana_outras)), false) as suspeito
from comparacao
