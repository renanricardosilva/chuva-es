-- Chuva acima de 80 mm em uma hora é possível, mas raríssima: cada caso precisa ser conferido
-- (com as estações vizinhas e as notícias do dia) antes de entrar num boletim. Severidade: aviso.
{{ config(severity='warn') }}

select m.id_estacao, m.data_hora_utc, m.valor
from {{ ref('stg_ambiental__medicoes') }} as m
join {{ ref('stg_ambiental__variaveis') }} as v using (id_variavel)
where v.codigo_variavel = 'precipitacao'
  and m.valor > 80
