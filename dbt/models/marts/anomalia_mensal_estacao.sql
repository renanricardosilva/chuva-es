-- Contrato v1 (ADR 0009): estação × mês, com a chuva, a climatologia da estação e a razão (ADR 0006)
{{ config(indexes=[{'columns': ['id_estacao', 'mes'], 'unique': True}]) }}

select
    a.id_estacao,
    a.mes,
    a.ano,
    a.mes_do_ano,
    a.total_mm,
    a.climatologia_mm,
    a.razao,
    a.classe,
    q.suspeito
from {{ ref('int_anomalia_mensal_estacao') }} as a
join {{ ref('int_qc_anomalia_estacao') }} as q using (id_estacao, mes)
