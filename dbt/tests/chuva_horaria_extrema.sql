-- Chuva acima de 80 mm em uma hora é possível, mas raríssima: cada caso precisa ser conferido
-- (com as estações vizinhas e as notícias do dia) antes de entrar num boletim. Severidade: aviso.
-- Os casos já conferidos estão em seeds/valores_conferidos.csv e não aparecem de novo, a menos que o valor mude.
{{ config(severity='warn') }}

select e.sigla_fonte, e.codigo_estacao, e.nome_estacao, m.data_hora_local, m.valor
from {{ ref('stg_ambiental__medicoes') }} as m
join {{ ref('stg_ambiental__variaveis') }} as v using (id_variavel)
join {{ ref('estacoes') }} as e using (id_estacao)
left join {{ ref('valores_conferidos') }} as c
       on c.escala = 'hora'
      and c.sigla_fonte = e.sigla_fonte
      and c.codigo_estacao = e.codigo_estacao
      and c.periodo = m.data_hora_local
      and c.valor_mm = m.valor
where v.codigo_variavel = 'precipitacao'
  and m.valor > 80
  and c.codigo_estacao is null
