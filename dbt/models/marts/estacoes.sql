-- Contrato v1 (ADR 0009): uma linha por estação, com a região e as coordenadas
select
    e.id_estacao,
    e.codigo_estacao,
    e.nome_estacao,
    f.sigla_fonte,
    e.situacao,
    r.id_municipio,
    r.nome_municipio,
    r.nome_microrregiao,
    r.nome_macrorregiao,
    e.latitude,
    e.longitude,
    e.altitude_m,
    e.data_inicio_operacao
from {{ ref('stg_ambiental__estacoes') }} as e
join {{ ref('stg_ambiental__fontes') }} as f using (id_fonte)
join {{ ref('int_estacoes_regiao') }} as r using (id_estacao)
