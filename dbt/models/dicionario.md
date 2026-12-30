{% docs id_estacao %}
Identificador interno da estação neste banco. Serve para juntar as tabelas do contrato. Fora do banco, identifique a estação por `sigla_fonte` + `codigo_estacao`, que não mudam se o banco for recriado.
{% enddocs %}

{% docs mes %}
Mês, representado pelo dia 1 (ex.: `2026-11-01`). Os meses seguem o horário de Vitória, e não o UTC em que o INMET publica os dados (ADR 0004).
{% enddocs %}

{% docs mes_do_ano %}
Mês do calendário, de 1 (janeiro) a 12 (dezembro).
{% enddocs %}

{% docs ano %}
Ano civil do mês, no horário de Vitória.
{% enddocs %}

{% docs classe %}
Confiança do mês, pela completude (ADR 0004):

- `válido`: 90% ou mais das horas com registro;
- `válido, baixa confiança`: de 75% a menos de 90%;
- `excluído`: menos de 75%. O total de chuva existe, mas está subestimado e não entra na climatologia nem na anomalia.
{% enddocs %}

{% docs suspeito %}
Verdadeiro quando a chuva do mês destoa demais das outras estações do estado, o que costuma indicar defeito no pluviômetro. Os meses suspeitos ficam fora das médias regionais, mas continuam aqui para conferência. Regra em `int_qc_anomalia_estacao`.
{% enddocs %}

{% docs razao %}
Chuva do mês dividida pela climatologia: 1 = normal, 0,8 = 20% abaixo do normal, 1,5 = 50% acima (ADR 0006). Para mostrar em porcentagem de desvio: `(razao - 1) * 100`.
{% enddocs %}

{% docs nivel %}
Nível territorial da linha: `estado`, `macrorregião` ou `microrregião`. **Filtre sempre por um nível**: somar ou tirar média de níveis diferentes conta a mesma chuva mais de uma vez.
{% enddocs %}

{% docs regiao %}
Nome da região no nível indicado. No nível `estado`, é sempre `Espírito Santo`. As regiões são as de planejamento da Lei Estadual 9.768/2011.
{% enddocs %}

{% docs data_merge %}
Dia do MERGE: a chuva das 10h da véspera às 9h desta data, no horário de Vitória. **Não é o dia civil** usado nas tabelas das estações (ADR 0010).
{% enddocs %}

{% docs nivel_grade %}
Nível territorial da linha: `município`, `microrregião`, `macrorregião` ou `estado`. **Filtre sempre por um nível**: somar ou tirar média de níveis diferentes conta a mesma chuva mais de uma vez.
{% enddocs %}

{% docs regiao_grade %}
Nome do território no nível indicado. No nível `estado`, é sempre `Espírito Santo`. As ilhas oceânicas ficam de fora.
{% enddocs %}

{% docs id_municipio_grade %}
Código IBGE do município, com 7 dígitos. Nulo nos outros níveis.
{% enddocs %}

{% docs fracao_com_pluviometro %}
Fração da área do território cuja célula teve ao menos um pluviômetro usado pelo INPE, de 0 a 1. Perto de 0, o valor veio quase todo do satélite e merece menos confiança.
{% enddocs %}

{% docs dias_com_chuva %}
Dias em que choveu 1 mm ou mais, em média, sobre o município. Nas regiões e no estado, é a média dos municípios pela área: 12,5 quer dizer que, num lugar típico da região, choveu em 12 ou 13 dias.
{% enddocs %}
