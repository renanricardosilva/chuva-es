{# A grade do MERGE como o INPE publica: uma linha por célula de 10 km e dia, sem nenhuma correção (ADR 0010). #}
select
    data,
    id_celula,
    chuva_mm,
    estacoes as n_pluviometros
from {{ source('merge', 'merge_diario') }}
