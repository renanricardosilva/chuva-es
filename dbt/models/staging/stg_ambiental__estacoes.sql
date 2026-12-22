-- Estações, com latitude e longitude em graus (SIRGAS 2000) além da geometria
select
    id_estacao,
    codigo              as codigo_estacao,
    nome                as nome_estacao,
    id_fonte,
    id_municipio,
    situacao,
    altitude_m,
    data_inicio_operacao,
    st_y(geom)          as latitude,
    st_x(geom)          as longitude,
    geom
from {{ source('ambiental', 'dim_estacao') }}
