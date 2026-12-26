-- Mês com mais de 700 mm é possível, mas raríssimo no ES: cada caso precisa ser conferido. Severidade: aviso.
-- Os casos já conferidos estão em seeds/valores_conferidos.csv e não aparecem de novo, a menos que o valor mude.
{{ config(severity='warn') }}

select e.sigla_fonte, e.codigo_estacao, e.nome_estacao, m.mes, m.total_mm
from {{ ref('chuva_mensal_estacao') }} as m
join {{ ref('estacoes') }} as e using (id_estacao)
left join {{ ref('valores_conferidos') }} as c
       on c.escala = 'mês'
      and c.sigla_fonte = e.sigla_fonte
      and c.codigo_estacao = e.codigo_estacao
      and c.periodo = m.mes
      and c.valor_mm = m.total_mm
where m.total_mm > 700
  and c.codigo_estacao is null
