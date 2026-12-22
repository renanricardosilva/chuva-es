select
    id_microrregiao,
    nome  as nome_microrregiao,
    id_macrorregiao
from {{ source('ambiental', 'dim_microrregiao') }}
