# 0006 — Série regional ano a ano pelo método das anomalias

- **Data:** 2026-11-29
- **Status:** aceita; complementada em 2026-12-01 pelo controle de qualidade (ver [Revisão](#revisão-01122026-controle-de-qualidade)), em 2026-12-03 pelo estado com uma macrorregião ausente (ver [Revisão](#revisão-03122026-estado-com-uma-macrorregião-ausente)) e em 2026-12-10 pela validação cruzada (ver [Revisão](#revisão-10122026-o-que-a-validação-cruzada-diz-sobre-a-média-pela-macrorregião))
- **Relação:** complementa a [ADR 0004](0004-convencoes-de-agregacao.md) e a [ADR 0005](0005-media-estadual.md); base das views de anomalia (#58) e da página 2 do painel (histórias de usuário 1 e 3)

## Contexto

As histórias 1 e 3 comparam a chuva de um ano escolhido com a média histórica, mês a mês e no acumulado do ano, por região e em percentual.

Na climatologia, as duas etapas da ADR 0004 tornam a média regional robusta às falhas: cada estação entra com a sua própria média de longo prazo. No ano a ano, isso não acontece. Se a chuva de uma região num mês for a média direta das estações que funcionaram, a composição da média muda a cada falha: quando a estação mais chuvosa para, a região parece mais seca do que foi.

A exploração do banco (29/11/2026, de nov/2006 a out/2026, 240 meses) mostrou o tamanho do problema:

| Macrorregião | Estações | Meses com 0 válidas | Meses com 1 válida |
|---|---|---|---|
| Central | 2 | 7 | 136 (57%) |
| Metropolitana | 5 | 0 | 12 |
| Norte | 3 | 0 | 63 |
| Sul | 3 | 5 | 6 |

Na literatura, Jones e Hulme (1996)* compararam formas de combinar séries de estações numa série regional e concluíram que ela é mais bem produzida a partir de **anomalias** (ou anomalias padronizadas) do que dos valores brutos. É a base de conjuntos de dados como os do Climatic Research Unit (CRU). Cada estação é comparada consigo mesma, e a região é a média dessas comparações; por isso, a falta de uma estação muda pouco o resultado.

\* JONES, P. D.; HULME, M. Calculating regional climatic time series for temperature and precipitation: methods and illustrations. *International Journal of Climatology*, v. 16, n. 4, p. 361–377, 1996.

## Decisão

1. **Anomalia da estação:** razão entre a chuva do mês e a climatologia da estação naquele mês do calendário (ADR 0004, item 6). Uma razão de 0,8 significa "choveu 80% do normal". Só entram os meses não excluídos (completude ≥ 75%) de estações que têm climatologia naquele mês.
2. **Anomalia da macrorregião:** média simples das razões das estações válidas no mês, com **mínimo de 1 estação**. O número de estações usadas é registrado.
3. **Meses de baixa confiança** (75% a 90% das horas): entram, **sinalizados**, com a contagem por região e mês.
4. **Chuva da macrorregião em mm:** anomalia da macrorregião × climatologia regional do mês (`vw_climatologia_mensal_regiao`). Num mês com razão 1, a página 2 mostra o mesmo valor da página 1.
5. **Estado:** média simples da chuva em mm das 4 macrorregiões (ADR 0005), só nos meses em que todas têm valor. A anomalia do estado é essa chuva dividida pela climatologia do estado.
6. **Acumulado do ano:** soma dos meses com valor, comparada com a soma da climatologia **dos mesmos meses**. A anomalia do acumulado (%) é a razão entre os dois, menos 1. A regra vale para o ano corrente (dados até out/2026) e para os meses sem estação válida.
7. **Período de referência:** a climatologia de toda a série disponível (2006–2026), incluindo o próprio ano avaliado. Não é a normal climatológica oficial do INMET (1991–2020).
8. **Transparência:** por região e mês, o número de estações usadas e de meses de baixa confiança. No painel, até que data vão os dados e quantos meses entraram no acumulado.

## Alternativas consideradas

- **Média direta em mm das estações com dado:** a composição da média muda a cada falha (o mesmo motivo pelo qual foi descartada na climatologia, ADR 0004).
- **Anomalia como diferença em mm:** as estações chuvosas, que variam mais em mm, dominariam a média regional; e a conversão de volta pode produzir chuva negativa num mês seco.
- **Anomalia padronizada** (diferença dividida pelo desvio-padrão): exige um desvio-padrão confiável por estação e mês, frágil com 5 a 20 anos de dados, e é menos intuitiva para o público.
- **Preencher as falhas antes** (inverso da distância, razão normal, ponderação regional, regressão, redes neurais): a literatura não aponta um método vencedor universal, e o desempenho depende da densidade da rede e do relevo. A escolha exige validação cruzada na própria rede, que é o experimento da #64; o resultado pode levar à revisão desta ADR.
- **Produtos em grade** (BR-DWGD, de Xavier et al.; MERGE, do CPTEC/INPE): incorporam as próprias estações do INMET e, no caso do BR-DWGD, terminam em março de 2024. Ficam como referência para comparações futuras.
- **Mínimo de 2 estações ou de metade da rede da região:** a Central ficaria sem valor em 143 dos 240 meses (60%), e a Norte, em 63.

## Consequências

- Na Central, em mais da metade dos meses, a anomalia da região é a de uma única estação. O número de estações usadas aparece no painel.
- Nos meses secos, a climatologia é pequena e a razão fica instável (com 23 mm de média, 60 mm já dão 260%). O percentual de um mês seco isolado deve ser lido com cautela; o indicador principal é o acumulado do ano.
- Ficam sem valor 7 meses na Central e 5 no Sul, e o estado, em até 12 meses.
- A conversão para mm é uma estimativa: Jones e Hulme observam que a volta das anomalias às unidades originais pode alterar a série de forma não trivial.
- Como a climatologia de referência inclui toda a série, a entrada de novos anos muda ligeiramente as anomalias dos anos anteriores.
- **Revisão prevista:** depois do experimento de validação cruzada (#64), e se a série ganhar fontes ou estações novas.

## Revisão (01/12/2026): controle de qualidade

### O que mudou

A conferência dos meses extremos da anomalia por estação (#58) mostrou que a maioria dos valores muito altos ou muito baixos é real, porque as outras estações do estado no mesmo mês contam a mesma história (por exemplo, a seca de janeiro de 2015, com todas as estações entre 0 e 22% do normal). Mas mostrou também um zero falso provável: Nova Venécia (A623) em março de 2021, com 0 mm num mês em que as outras estações ficaram entre 54% e 175% do normal. Pelo item 2 da decisão, um zero assim entra na média da macrorregião e inventa uma seca regional.

### Decisão

1. **Consistência espacial** (#48): a razão de cada estação é comparada com a **mediana das razões das outras estações do estado** no mesmo mês, com pelo menos 5 outras. As regiões têm de 2 a 5 estações, poucas para a comparação interna, e as anomalias se mostraram coerentes na escala do estado.
2. **Suspeito para baixo:** razão menor que 0,1 com a mediana das outras de pelo menos 0,5. **Suspeito para cima:** razão maior que 2 e maior que 4 vezes a mediana das outras.
3. **Só são julgados os meses com climatologia da estação de pelo menos 50 mm.** Na estação seca, a razão é instável (item 1 das consequências) e a chuva é irregular no espaço (frentes frias que molham uma faixa e deixam outra seca); sem esse piso, 11 dos 15 suspeitos eram de junho a setembro, quase todos com perfil de chuva irregular, e não de defeito.
4. **Os suspeitos ficam fora das anomalias regionais** e continuam visíveis na `vw_qc_anomalia_estacao`, para revisão. Os meses não julgados (sem vizinhas suficientes ou secos) são mantidos.

A política de excluir, e não só sinalizar, segue um critério: um zero falso puxa a média da região, enquanto a ausência de uma estação é compensada pelas outras. Quando a estação suspeita é a única da região no mês, a região fica sem valor naquele mês, e o acumulado segue o item 6.

### Resultado (01/12/2026)

| Situação | Meses de estação |
|---|---|
| consistente | 1.667 |
| não julgado: mês seco | 464 |
| sem vizinhas suficientes (sobretudo 2006–2008) | 50 |
| suspeito: acima das vizinhas | 3 |
| suspeito: abaixo das vizinhas | 3 |

Os 6 suspeitos: Presidente Kennedy (A622) em set/2010, jan/2011, fev/2011 e set/2017; Santa Leopoldina (A613) em jan/2018; Nova Venécia (A623) em mar/2021. As três estações já tinham registro de períodos com falhas só do pluviômetro, encontrados na carga da série histórica (#29): A622 em 2012, A613 em 2017–2018 e A623 em 2012–2016. O suspeito de Santa Leopoldina, em jan/2018, cai dentro do período de falhas conhecido da estação.

### Limites

- Os limiares foram calibrados olhando os próprios dados (os 7 extremos da #58 e a lista de suspeitos), com o motivo físico registrado antes; são uma escolha documentada, e não um padrão da literatura.
- Cerca de 21% dos meses de estação ficam sem julgamento por serem secos: um zero falso na estação seca passa sem detecção. O efeito no acumulado do ano em mm é pequeno, mas a anomalia mensal da região, nesses meses, fica mais exposta.
- A revisão manual dos suspeitos é parte do método: a lista deve ser olhada a cada nova carga de dados.

## Revisão (03/12/2026): estado com uma macrorregião ausente

### O que mudou

Pelo item 5 da decisão, o estado seguia a ADR 0005: média das 4 macrorregiões, só nos meses em que todas têm valor. Na série ano a ano, isso deixava o estado sem 12 meses (7 da Central e 5 do Sul, nunca dois ao mesmo tempo); 2015, por exemplo, perdia setembro e outubro. A pergunta veio do uso do painel: por que o estado some quando falta uma única região?

A ADR 0005 foi escrita para a climatologia, em milímetros, em que trocar a composição da média muda o resultado. No espaço das anomalias, o argumento é outro: as anomalias são coerentes na escala do estado, a ponto de o controle de qualidade (#48) comparar cada estação com a mediana estadual.

### Decisão

1. O estado é calculado quando **todas as macrorregiões menos uma** têm valor.
2. A macrorregião ausente entra com a **anomalia média das outras** aplicada à **sua própria climatologia**; a chuva do estado continua sendo a média em mm das 4 macrorregiões, como na ADR 0005.
3. Com as 4 presentes, a conta é exatamente a da ADR 0005 (o termo de preenchimento vale zero): os meses que já existiam não mudam.
4. A coluna `n_macrorregioes` mostra quantas macrorregiões tinham valor no mês, para a sinalização no painel.

### Alternativas consideradas

- **Manter a regra das 4 macrorregiões:** coerente com a ADR 0005, mas com lacunas que o leitor percebe como falha do painel, e não como limite dos dados.
- **Média das anomalias de todas as estações do estado:** simples, mas devolve à Metropolitana (5 das 13 estações) o peso que a ADR 0005 quis evitar.
- **Média das anomalias das macrorregiões disponíveis, convertida pela climatologia do estado:** muda ligeiramente também os meses completos, porque a média dos produtos não é o produto das médias.

### Consequências

- O estado passa a ter os 240 meses da série; nos 12 meses com uma macrorregião ausente, o valor é uma estimativa que supõe que a região ausente seguiu a anomalia das outras.
- A página 1 (climatologia) não muda: lá as 4 macrorregiões estão sempre presentes.

## Revisão (10/12/2026): o que a validação cruzada diz sobre a média pela macrorregião

### O que mudou

O experimento da #64 testou, na escala de uma estação, o método desta ADR: estimar a chuva de uma estação pela anomalia média das estações da mesma macrorregião (a "razão normal"). Ele ficou em terceiro lugar entre os métodos que usam vizinhas, com RMSE de 61,5 mm, contra 56,0 mm da mesma razão calculada com as 3 estações mais próximas e 55,6 mm do IDW (resultados completos na [revisão de 10/12/2026 da ADR 0004](0004-convencoes-de-agregacao.md#revisão-10122026-validação-cruzada-dos-métodos-de-preenchimento)).

### Leitura

- **A macrorregião é uma divisão administrativa, e não climática:** a Metropolitana mistura litoral e serra; a Central tem só 2 estações, e em 41% dos testes dela não havia outra estação da macrorregião com dado.
- **O painel não fica invalidado:** aqui, a média das razões **resume** a macrorregião (por definição, todas as estações dela contam), e não estima uma estação. Preencher uma estação e resumir uma região são perguntas diferentes.
- **O experimento apoia o uso de razões em vez de milímetros** (decisão 1): as razões tiveram viés entre −3 e 0 mm em todas as macrorregiões, enquanto a média ponderada em milímetros (IDW) superestimou as macrorregiões mais secas.

### Decisão

Nada muda nas views do painel. Se a série regional passar a usar meses preenchidos, o preenchimento de cada estação seguirá a ponderação regional da ADR 0004, e não a média da macrorregião.
