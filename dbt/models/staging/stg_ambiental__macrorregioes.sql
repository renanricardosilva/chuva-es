select
    id_macrorregiao,
    nome  as nome_macrorregiao
from {{ source('ambiental', 'dim_macrorregiao') }}
