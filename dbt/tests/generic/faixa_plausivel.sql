{#
    Falha nas linhas com valor fora da faixa [min_valor, max_valor]. Nulos não são avaliados (o not_null cuida deles).
    Qualquer um dos limites pode ser omitido.
#}
{% test faixa_plausivel(model, column_name, min_valor=none, max_valor=none) %}
select {{ column_name }} as valor_fora_da_faixa
from {{ model }}
where {{ column_name }} is not null
  and (
      {% if min_valor is not none %}{{ column_name }} < {{ min_valor }}{% else %}false{% endif %}
      or {% if max_valor is not none %}{{ column_name }} > {{ max_valor }}{% else %}false{% endif %}
  )
{% endtest %}
