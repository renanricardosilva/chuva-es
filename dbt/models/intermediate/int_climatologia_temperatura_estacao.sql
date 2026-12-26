-- Temperatura média de cada mês do calendário por estação: média dos meses válidos (inclusive os de baixa
-- confiança), com mínimo de 5 anos naquele mês, a mesma regra da chuva (ADR 0004)
select
    id_estacao,
    extract(month from mes)::int     as mes_do_ano,
    avg(temperatura_media_c)         as temperatura_media_c,
    count(*)                         as n_anos,
    min(extract(year from mes))::int as ano_inicio,
    max(extract(year from mes))::int as ano_fim
from {{ ref('int_temperatura_mensal_estacao') }}
where classe <> 'excluído'
group by id_estacao, mes_do_ano
having count(*) >= 5
