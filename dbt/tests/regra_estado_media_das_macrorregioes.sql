-- Regra da ADR 0005: nos meses com todas as macrorregiões, a chuva do estado é a média simples da chuva das
-- macrorregiões, e a climatologia do estado é a média das climatologias delas.
{{ config(severity='error') }}

with macro as (
    select mes, avg(chuva_mm) as media_chuva, avg(climatologia_mm) as media_climatologia, count(*) as n
    from {{ ref('anomalia_mensal_regiao') }}
    where nivel = 'macrorregião'
    group by mes
)

select e.mes, e.chuva_mm, m.media_chuva, e.climatologia_mm, m.media_climatologia
from {{ ref('anomalia_mensal_regiao') }} as e
join macro as m using (mes)
where e.nivel = 'estado'
  and e.n_macrorregioes = m.n
  and e.n_macrorregioes = (select count(*) from {{ ref('stg_ambiental__macrorregioes') }})
  and (abs(e.chuva_mm - m.media_chuva) > 1e-6 or abs(e.climatologia_mm - m.media_climatologia) > 1e-6)
