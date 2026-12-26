-- Temperatura do ar fora de -5 °C a 45 °C não acontece no Espírito Santo: indica sensor com defeito.
-- Severidade: aviso, porque uma hora ruim quase não muda a média do mês; a média impossível é barrada na
-- int_temperatura_mensal_estacao.
{{ config(severity='warn') }}

select m.id_estacao, m.data_hora_utc, m.valor
from {{ ref('stg_ambiental__medicoes') }} as m
join {{ ref('stg_ambiental__variaveis') }} as v using (id_variavel)
where v.codigo_variavel = 'temperatura_ar'
  and (m.valor < -5 or m.valor > 45)
