-- Regra da ADR 0006: a climatologia de uma estação num mês do calendário é a média dos meses válidos, e a razão é
-- chuva / climatologia. Logo, a média das razões de cada estação em cada mês do calendário tem de ser 1.
-- Se não for, a climatologia e a anomalia estão usando conjuntos de meses diferentes.
-- Testada na camada intermediária, para barrar o contrato antes de as tabelas dele serem recriadas.
{{ config(severity='error') }}

select id_estacao, mes_do_ano, avg(razao) as media_das_razoes, count(*) as n_meses
from {{ ref('int_anomalia_mensal_estacao') }}
group by id_estacao, mes_do_ano
having abs(avg(razao) - 1) > 1e-9
