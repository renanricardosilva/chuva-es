-- Última carga de cada fonte, a partir do manifesto (#121): uma linha por fonte.
-- Uma execução carrega vários arquivos; executado_em é igual para todos eles.
with execucoes as (
    select
        fonte,
        executado_em,
        max(script)           as script,
        count(*)              as arquivos,
        sum(linhas)           as linhas,
        sum(linhas_novas)     as linhas_novas,
        sum(linhas_alteradas) as linhas_alteradas,
        -- em UTC e sem fuso, para não aparecer deslocado no fuso de quem consulta
        min(inicio_utc) at time zone 'UTC' as dados_desde_utc,
        max(fim_utc)    at time zone 'UTC' as dados_ate_utc
    from {{ source('ambiental', 'manifesto_ingestao') }}
    group by fonte, executado_em
)

select distinct on (fonte)
    fonte,
    executado_em,
    script,
    arquivos,
    linhas,
    linhas_novas,
    linhas_alteradas,
    dados_desde_utc,
    dados_ate_utc
from execucoes
order by fonte, executado_em desc
