{#
    Rx5day (ETCCDI): a maior chuva acumulada em 5 dias seguidos, por estação e período (ADR 0008, revisão de
    26/12/2026). O Rx1day vem junto, para comparar e para os testes.

    Dia válido e período válido: as mesmas regras dos outros índices de extremos (ADR 0008, #99).
    Dia em falha dentro da janela: entra como zero, como no ClimDex. O índice só pode sair menor do que o real,
    nunca maior; rx5day_dias_em_falha diz quantos dias da janela faltaram.
    Janela sempre inteira dentro do período, como a sequência seca, para que os períodos sejam comparáveis.
#}
with dia_valido as (
    select d.id_estacao, d.dia, d.chuva_mm
    from {{ ref('int_chuva_diaria_estacao') }} as d
    left join {{ ref('int_qc_anomalia_estacao') }} as q
           on q.id_estacao = d.id_estacao
          and q.mes = date_trunc('month', d.dia)::date
    where d.completo
      and not coalesce(q.suspeito, false)
),

dia_periodo as (
    select v.*, 'primavera'::text as periodo, extract(year from v.dia)::int as ano
    from dia_valido as v
    where extract(month from v.dia) in (10, 11, 12)
    union all
    select v.*, 'verão'::text, extract(year from v.dia)::int
    from dia_valido as v
    where extract(month from v.dia) in (1, 2, 3)
    union all
    -- o ano hidrológico começa em outubro: de janeiro a setembro, o dia pertence ao ano que começou no ano anterior
    select v.*, 'ano hidrológico'::text,
           extract(year from v.dia)::int - case when extract(month from v.dia) < 10 then 1 else 0 end
    from dia_valido as v
),

por_mes as (
    select id_estacao, periodo, ano, date_trunc('month', dia)::date as mes, count(*) as dias_validos
    from dia_periodo
    group by id_estacao, periodo, ano, mes
),

por_periodo as (
    -- um mês sem nenhum dia válido não aparece em por_mes e, portanto, também não conta como mês aceito
    select
        id_estacao, periodo, ano,
        sum(dias_validos)::int as dias_validos,
        count(*) filter (where ((mes + interval '1 month')::date - mes) - dias_validos <= 3) as meses_aceitos,
        case when periodo = 'ano hidrológico' then 12 else 3 end           as meses_esperados,
        make_date(ano, case when periodo = 'verão' then 1 else 10 end, 1)  as inicio
    from por_mes
    group by id_estacao, periodo, ano
),

com_fim as (
    select
        p.*,
        (p.inicio + make_interval(months => p.meses_esperados))::date - 1 as fim
    from por_periodo as p
),

com_validade as (
    select
        c.*,
        (c.fim - c.inicio + 1) - c.dias_validos as dias_em_falha,
        c.meses_aceitos = c.meses_esperados
            and (c.periodo <> 'ano hidrológico' or (c.fim - c.inicio + 1) - c.dias_validos <= 15) as valido
    from com_fim as c
),

-- todos os dias do calendário de cada período válido: a janela conta dias, e não linhas
calendario as (
    select v.id_estacao, v.periodo, v.ano, v.inicio, g.dia::date as dia
    from com_validade as v
    cross join lateral generate_series(v.inicio::timestamp, v.fim::timestamp, interval '1 day') as g (dia)
    where v.valido
),

janela as (
    select
        c.id_estacao, c.periodo, c.ano, c.inicio, c.dia,
        d.chuva_mm,
        sum(coalesce(d.chuva_mm, 0)) over cinco_dias        as chuva_5d_mm,
        count(*) filter (where d.dia is null) over cinco_dias as dias_em_falha
    from calendario as c
    left join dia_periodo as d using (id_estacao, periodo, ano, dia)
    window cinco_dias as (
        partition by c.id_estacao, c.periodo, c.ano
        order by c.dia
        rows between 4 preceding and current row
    )
),

rx1day as (
    select id_estacao, periodo, ano, max(chuva_mm) as rx1day_mm
    from janela
    group by id_estacao, periodo, ano
),

-- a janela de maior chuva; no empate, a que tem menos dias em falha e, depois, a primeira
rx5day as (
    select distinct on (id_estacao, periodo, ano)
        id_estacao, periodo, ano,
        chuva_5d_mm   as rx5day_mm,
        dia - 4       as rx5day_inicio,
        dia           as rx5day_fim,
        dias_em_falha as rx5day_dias_em_falha
    from janela
    where dia >= inicio + 4
    order by id_estacao, periodo, ano, chuva_5d_mm desc, dias_em_falha, dia
)

select
    v.id_estacao,
    v.periodo,
    v.ano,
    case when v.periodo = 'ano hidrológico'
         then v.ano::text || '/' || right((v.ano + 1)::text, 2)
         else v.ano::text
    end as rotulo,
    v.dias_em_falha,
    v.valido,
    a.rx1day_mm,
    b.rx5day_mm,
    b.rx5day_inicio,
    b.rx5day_fim,
    b.rx5day_dias_em_falha
from com_validade as v
left join rx1day as a using (id_estacao, periodo, ano)
left join rx5day as b using (id_estacao, periodo, ano)
