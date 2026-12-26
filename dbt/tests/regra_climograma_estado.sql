-- Regra da ADR 0005 no climograma: a temperatura do estado é a média simples das 4 macrorregiões,
-- e não a das estações.
{{ config(severity='error') }}

with macro as (
    select mes_do_ano, avg(temperatura_media_c) as media, count(temperatura_media_c) as n
    from {{ ref('climograma_mensal_regiao') }}
    where nivel = 'macrorregião'
    group by mes_do_ano
)

select e.mes_do_ano, e.temperatura_media_c, m.media, m.n
from {{ ref('climograma_mensal_regiao') }} as e
join macro as m using (mes_do_ano)
where e.nivel = 'estado'
  and (
      (e.temperatura_media_c is not null
          and (m.n <> (select count(*) from {{ ref('stg_ambiental__macrorregioes') }})
               or abs(e.temperatura_media_c - m.media) > 1e-6))
      or (e.temperatura_media_c is null
          and m.n = (select count(*) from {{ ref('stg_ambiental__macrorregioes') }}))
  )
