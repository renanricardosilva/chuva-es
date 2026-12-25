{#
    Falha se a combinação das colunas se repete: confere o grão da tabela (ex.: uma linha por estação e mês).
    Uso: - combinacao_unica: {arguments: {colunas: [id_estacao, mes]}}
#}
{% test combinacao_unica(model, colunas) %}
select {{ colunas | join(', ') }}, count(*) as n
from {{ model }}
group by {{ colunas | join(', ') }}
having count(*) > 1
{% endtest %}
