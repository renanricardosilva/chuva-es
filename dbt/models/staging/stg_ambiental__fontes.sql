select
    id_fonte,
    sigla  as sigla_fonte,
    nome   as nome_fonte,
    url    as url_fonte
from {{ source('ambiental', 'dim_fonte') }}
