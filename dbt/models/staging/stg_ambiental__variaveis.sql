select
    id_variavel,
    codigo   as codigo_variavel,
    nome     as nome_variavel,
    unidade,
    agregacao
from {{ source('ambiental', 'dim_variavel') }}
