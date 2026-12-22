-- Medições horárias, com o horário de Vitória ao lado do UTC (ADR 0004: os meses e os dias seguem o horário local)
select
    id_estacao,
    id_variavel,
    data_hora_utc,
    data_hora_utc at time zone 'America/Sao_Paulo' as data_hora_local,
    valor
from {{ source('ambiental', 'f_medicao') }}
