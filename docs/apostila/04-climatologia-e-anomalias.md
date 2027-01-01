# 4. Climatologia e anomalias

## Climatologia: o "normal" de cada mês

A **climatologia** de uma estação é a chuva média de cada mês do calendário: a média de todos os janeiros, de todos os fevereiros, e assim por diante. Ela responde à pergunta "quanto costuma chover aqui em novembro?".

A Organização Meteorológica Mundial define a **normal climatológica** como a média de 30 anos (hoje, 1991 a 2020). As estações automáticas do ES só existem desde 2006, então o projeto usa a **média do período** (2006 a 2026) e diz isso por extenso no painel: "média do período", e não "normal". A diferença importa: a média do período inclui o próprio ano avaliado e muda um pouco a cada mês novo.

## Completude: quando um mês vale

Um mês com metade das horas sem registro não pode entrar na média como se fosse completo. A **completude** é a razão entre as horas com registro e as horas do mês, calculadas pelo calendário no horário de Vitória (um mês de 31 dias tem 744 horas; no mês em que começava o horário de verão, 743). As regras da [ADR 0004](../decisoes/0004-convencoes-de-agregacao.md):

| Completude | Classe | Uso |
|---|---|---|
| ≥ 90% | válido | entra em tudo |
| 75% a 90% | válido, baixa confiança | entra, e é contado à parte |
| < 75% | excluído | não entra |

A climatologia de um mês do calendário exige **pelo menos 5 anos válidos** naquele mês. É um compromisso: 10 anos dariam médias mais estáveis, mas deixariam várias estações sem climatologia.

## Climatologia regional: média em duas etapas

A chuva média de uma região **não** é a média de todas as medições das suas estações. Ela é feita em duas etapas:

1. a climatologia de cada estação;
2. a média simples das climatologias das estações da região.

Por quê? Se uma estação falha em alguns anos, a média direta mudaria de composição de um ano para outro, e a média da região oscilaria por causa da falha, e não da chuva. Em duas etapas, a falha reduz os anos daquela estação, mas não muda quais estações compõem a região.

O **estado** é a média simples das 4 macrorregiões ([ADR 0005](../decisoes/0005-media-estadual.md)). Uma média das 13 estações daria à Metropolitana, onde há mais estações, um peso de cerca de 38%.

## O climograma: chuva e temperatura juntas

O **climograma** mostra, mês a mês, a chuva média e a temperatura média de um lugar. A temperatura segue as mesmas regras da chuva: completude, mínimo de 5 anos e média em duas etapas (revisão de 26/12/2026 da [ADR 0004](../decisoes/0004-convencoes-de-agregacao.md#revisão-26122026-a-temperatura-e-o-climograma)).

- **Mês seco:** a chuva, em mm, não passa do dobro da temperatura, em °C (critério de Bagnouls e Gaussen). É uma regra prática, e não um balanço hídrico.
- **O resultado:** 4 meses secos na Central, 3 no Norte e no estado, 1 no Sul e nenhum na Metropolitana. No estado, julho é seco por 0,3 mm: um mês em cima do limite pode mudar de lado com mais um ano de dados.
- **O cuidado:** a média da Metropolitana (24,2 °C em janeiro) junta o litoral (26,4 °C) e a serra (20,5 °C) e não descreve nenhum dos dois. **Uma média pode estar certa e não existir em lugar nenhum.**

## Anomalia: o desvio do normal, como razão

A **anomalia** diz quanto um mês fugiu do normal. O projeto a mede como **razão**: a chuva do mês dividida pela climatologia da estação naquele mês.

- 1,0 = choveu exatamente a média;
- 0,6 = choveu 60% da média (anomalia de −40%);
- 1,3 = choveu 30% acima da média.

Por construção, a média das razões de uma estação num mês do calendário é exatamente 1. O projeto usa isso como teste: a conferência deu 1 nas 156 combinações de estação e mês.

### Por que razão, e não diferença em mm

Uma diferença de 50 mm é enorme em agosto (o mês todo tem uns 50 mm) e pequena em dezembro (uns 200 mm). A razão põe meses e estações diferentes na mesma escala.

## A série regional: o método das anomalias

Para dizer se uma **região** está acima ou abaixo do normal num mês, o projeto segue o **método das anomalias** (Jones e Hulme, 1996; [ADR 0006](../decisoes/0006-anomalias-regionais.md)):

1. calcula a razão de cada estação, comparada **consigo mesma**;
2. faz a média das razões das estações válidas da região;
3. volta a mm multiplicando pela climatologia regional.

A vantagem: se uma estação muito chuvosa falha num mês, a média das razões quase não muda, enquanto uma média direta em mm cairia e pareceria seca. O estado, quando falta uma macrorregião, usa para ela a anomalia média das outras aplicada à climatologia dela (revisão de 03/12/2026).

O **acumulado do ano** é comparado com a soma das climatologias **dos mesmos meses**. Assim, 2026 até novembro é comparado com janeiro a novembro, e não com o ano inteiro.

## Controle de qualidade por consistência espacial

O zero falso (capítulo 2) não aparece olhando uma estação sozinha: zero de chuva pode ser seca. Ele aparece quando a estação **destoa das vizinhas**. A view `vw_qc_anomalia_estacao` compara a razão de cada estação com a mediana das outras estações do estado no mesmo mês:

- **suspeito abaixo:** razão < 0,1 enquanto a mediana das outras é ≥ 0,5 (a estação diz "quase não choveu" e as outras dizem "choveu pelo menos metade do normal");
- **suspeito acima:** razão > 2 e mais de 4 vezes a mediana;
- sem julgamento com menos de 5 vizinhas ou em mês de média < 50 mm, quando a razão é instável.

Na primeira análise da série, **6 meses** foram marcados, todos em estações com falhas de pluviômetro já conhecidas, e ficam fora das médias regionais (são 5 desde a Sprint 9, porque a regra dos zeros suspeitos, abaixo, já retira um deles). A regra nasceu do zero falso de Nova Venécia em março de 2021: perder um mês é melhor que manter um zero falso.

## Zeros suspeitos: o pluviômetro que parecia seca

Em 2026, a estação de São Mateus marcou zero por 62 dias seguidos, de abril a junho. O equipamento continuava gravando, então a completude parecia perfeita. E o controle acima não julga meses secos. O zero falso passou pelos dois.

A solução veio da outra chuva do projeto, a grade do capítulo 10. Um trecho é **suspeito** quando a estação mede zero em 10 dias ou mais, em sequência, e a grade soma 20 mm ou mais no município, em pelo menos 3 desses dias ([ADR 0006](../decisoes/0006-anomalias-regionais.md#revisão-31122026-zeros-suspeitos)).

- **A regra aponta, e uma pessoa confere.** De 626 sequências longas de zero em 20 anos, 7 foram apontadas: 5 são defeito provável, e 2 ficaram duvidosas.
- **O dado original não é apagado.** A medição continua no banco, e a chuva daquele trecho conta como **ausente**.
- **O efeito não é pequeno.** Em outubro de 2026, o Sul passou de 8% abaixo para 39% acima do normal, e o estado, de 8% abaixo para 4% acima.
- **Um recorde caiu.** A maior sequência seca da série, 38 dias na média do estado em 2025/26, era o pluviômetro parado de São Mateus.

A lição vale para qualquer sensor: **um zero pode ser uma medida ou um defeito, e olhando só para ele não dá para saber**. É preciso uma segunda fonte.

## Mediana, e não média, para comparar

A **mediana** é o valor do meio quando os dados são ordenados. Ela resiste a extremos: um único temporal muda muito a média de um grupo pequeno, mas quase não muda a mediana. Por isso o controle de qualidade e a análise do El Niño (capítulo 6) usam medianas.

> **Para fixar.** O estado estava 21% acima da média em 2026 até outubro. Novembro de 2026 foi 15% acima da média de novembro. O acumulado subiu ou desceu?
>
> *Resposta:* desceu, para +20%. Novembro ficou acima da média, mas abaixo do ritmo do ano (+21%), e por isso puxou o acumulado para baixo.
