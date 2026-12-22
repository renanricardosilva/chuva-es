-- Municípios sem a geometria: os mapas continuam nas views do sql/05 (ADR 0009, decisão 1)
select
    id_municipio,
    nome  as nome_municipio,
    id_microrregiao
from {{ source('ambiental', 'dim_municipio') }}
