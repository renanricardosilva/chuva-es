-- Contrato v1 (ADR 0009): estação × mês, com a completude, a classe e o resultado do controle de qualidade (#48)
{{ config(indexes=[{'columns': ['id_estacao', 'mes'], 'unique': True}]) }}

select
    c.id_estacao,
    c.mes,
    c.total_mm,
    c.horas_com_registro,
    c.horas_do_mes,
    c.completude,
    c.classe,
    q.situacao                     as situacao_qc,
    coalesce(q.suspeito, false)    as suspeito
from {{ ref('int_chuva_mensal_estacao') }} as c
left join {{ ref('int_qc_anomalia_estacao') }} as q using (id_estacao, mes)
