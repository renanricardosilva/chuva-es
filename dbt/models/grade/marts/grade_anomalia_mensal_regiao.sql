{#
    Quanto cada mês fugiu do normal da grade. No mês em curso, a chuva é a acumulada até o último dia recebido,
    e a diferença fica nula: comparar meio mês com o normal do mês inteiro pareceria seca.
#}
select
    m.nivel,
    m.regiao,
    m.id_municipio,
    m.mes,
    m.ano,
    m.mes_do_ano,
    m.chuva_mm,
    c.chuva_media_mm                                                             as climatologia_mm,
    case when m.mes_fechado then m.chuva_mm - c.chuva_media_mm end               as anomalia_mm,
    case when m.mes_fechado then m.chuva_mm / nullif(c.chuva_media_mm, 0) end    as razao,
    m.n_dias,
    m.dias_do_mes,
    m.mes_fechado,
    m.fracao_com_pluviometro,
    m.dias_com_chuva,
    c.dias_com_chuva_medio                                                       as dias_com_chuva_normal,
    m.maior_chuva_dia_mm
from {{ ref('int_grade_chuva_mensal_regiao') }} as m
join {{ ref('grade_climatologia_mensal_regiao') }} as c
  on c.nivel = m.nivel
 and c.regiao = m.regiao
 and c.mes_do_ano = m.mes_do_ano
