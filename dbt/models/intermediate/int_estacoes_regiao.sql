-- Cada estação com o seu município, microrregião e macrorregião.
-- Junções à esquerda: estações sem município ficam, com a região nula (os modelos regionais as descartam).
select
    e.id_estacao,
    e.id_municipio,
    mu.nome_municipio,
    mi.id_microrregiao,
    mi.nome_microrregiao,
    ma.id_macrorregiao,
    ma.nome_macrorregiao
from {{ ref('stg_ambiental__estacoes') }} as e
left join {{ ref('stg_ambiental__municipios') }} as mu using (id_municipio)
left join {{ ref('stg_ambiental__microrregioes') }} as mi using (id_microrregiao)
left join {{ ref('stg_ambiental__macrorregioes') }} as ma using (id_macrorregiao)
