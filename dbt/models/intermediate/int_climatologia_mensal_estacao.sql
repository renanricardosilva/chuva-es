-- Climatologia mensal por estação: média dos meses válidos (inclusive os de baixa confiança),
-- com mínimo de 5 anos naquele mês do calendário (ADR 0004)
select
    id_estacao,
    extract(month from mes)::int     as mes_do_ano,
    avg(total_mm)                    as chuva_media_mm,
    count(*)                         as n_anos,
    min(extract(year from mes))::int as ano_inicio,
    max(extract(year from mes))::int as ano_fim
from {{ ref('int_chuva_mensal_estacao') }}
where classe <> 'excluído'
group by id_estacao, mes_do_ano
having count(*) >= 5
