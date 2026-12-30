-- O normal usa todos os anos de 1998 a 2025, em todo mês. Só no BigQuery, que tem a série inteira.
{{ config(enabled=(target.type == 'bigquery')) }}
select nivel, regiao, mes_do_ano, n_anos
from {{ ref('grade_climatologia_mensal_regiao') }}
where n_anos <> {{ var('grade_normal_fim') }} - {{ var('grade_normal_inicio') }} + 1
