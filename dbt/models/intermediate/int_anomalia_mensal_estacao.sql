-- Anomalia de cada mês por estação (ADR 0006): razão entre a chuva do mês e a climatologia da estação
-- naquele mês do calendário. Só os meses não excluídos de estações com climatologia naquele mês.
select
    c.id_estacao,
    c.mes,
    extract(year from c.mes)::int             as ano,
    cl.mes_do_ano,
    c.total_mm,
    cl.chuva_media_mm                         as climatologia_mm,
    c.total_mm / nullif(cl.chuva_media_mm, 0) as razao,
    c.classe
from {{ ref('int_chuva_mensal_estacao') }} as c
join {{ ref('int_climatologia_mensal_estacao') }} as cl
  on cl.id_estacao = c.id_estacao
 and cl.mes_do_ano = extract(month from c.mes)::int
where c.classe <> 'excluído'
