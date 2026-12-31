-- Trechos de zeros suspeitos na chuva, com o id da estação (ADR 0006, revisão de 31/12/2026)
select
    e.id_estacao,
    t.inicio_utc,
    t.fim_utc,
    t.conclusao,
    t.motivo
from {{ source('ambiental', 'trecho_suspeito') }} as t
join {{ source('ambiental', 'dim_fonte') }} as f on f.sigla = t.sigla_fonte
join {{ source('ambiental', 'dim_estacao') }} as e
  on e.id_fonte = f.id_fonte
 and e.codigo = t.codigo_estacao
