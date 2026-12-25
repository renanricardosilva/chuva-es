{#
    Falha nas linhas em que a expressão não é verdadeira (ex.: horas_com_registro <= horas_do_mes).
    Uma expressão nula também falha: a regra precisa ser verificável.
#}
{% test expressao_verdadeira(model, expressao, column_name=none) %}
select *
from {{ model }}
where not coalesce(({{ expressao }}), false)
{% endtest %}
