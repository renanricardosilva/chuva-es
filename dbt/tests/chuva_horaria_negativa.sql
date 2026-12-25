-- Chuva horária negativa é impossível: indica erro de leitura ou de carga.
-- Severidade: erro. No dbt build, este teste falhando impede que os modelos de cima sejam construídos.
{{ config(severity='error') }}

select m.id_estacao, m.data_hora_utc, m.valor
from {{ ref('stg_ambiental__medicoes') }} as m
join {{ ref('stg_ambiental__variaveis') }} as v using (id_variavel)
where v.codigo_variavel = 'precipitacao'
  and m.valor < 0
