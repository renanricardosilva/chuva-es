# 6. El Niño e La Niña

## O fenômeno

O **ENSO** (El Niño–Oscilação Sul) é a principal fonte de variação do clima de um ano para outro no planeta. A cada poucos anos, a superfície do Oceano Pacífico equatorial central e leste fica mais quente que o normal (**El Niño**) ou mais fria (**La Niña**). Isso desloca as áreas de chuva nos trópicos e, por **teleconexões** (efeitos à distância, pela circulação da atmosfera), muda a chuva em outros continentes.

No Brasil, o padrão conhecido do El Niño é **chuva acima do normal no Sul** e **seca no Norte e no Nordeste**. O **Sudeste fica na faixa de transição** entre os dois, onde o sinal é fraco e muda de um episódio para outro. Isso explica por que a pergunta "o El Niño traz seca ou chuva ao ES?" não tem resposta óbvia.

## Como o fenômeno é medido: ONI e RONI

O índice clássico é o **ONI** (*Oceanic Niño Index*): a anomalia da temperatura da superfície do mar na região **Niño 3.4** do Pacífico, em **trimestres móveis** (DJF, JFM, FMA...). Desde **fevereiro de 2026**, o índice oficial do CPC/NOAA é o **RONI** (*Relative ONI*): o Niño 3.4 **menos a média dos trópicos** (20°N a 20°S), reescalado. Por quê? Com o aquecimento global, o oceano todo esquenta, e o ONI passou a confundir "o Pacífico mais quente que o resto" (o que importa para a atmosfera) com "o planeta mais quente". O RONI mede só o contraste.

O projeto usa o **RONI como principal** e o **ONI como teste de sensibilidade**, porque toda a literatura anterior a 2026 usou o ONI ([ADR 0008](../decisoes/0008-analise-el-nino-la-nina.md)).

### Episódio oficial

Um trimestre isolado acima de +0,5 °C não é El Niño. A regra do CPC: **5 trimestres móveis seguidos** com o índice, arredondado a uma casa, além de **±0,5 °C**. O projeto calcula os episódios em SQL, com a técnica das ilhas (capítulo 3). Desde 2006, pelo RONI: **6 episódios de El Niño e 10 de La Niña**.

Um detalhe que custou uma conferência: o Python arredonda 2,25 para 2,2 (para o par mais próximo), e o PostgreSQL para 2,3. Como a fase depende do arredondamento, ela é calculada sempre no banco.

## A literatura sobre o ES

- **Grimm:** no centro-leste do Brasil, o efeito do ENSO pode **se inverter entre a primavera e o verão**. Por isso a análise separa as duas estações.
- **Trabalhos da UFES:** a La Niña tende a deslocar a ZCAS (Zona de Convergência do Atlântico Sul, a faixa de nuvens que traz as chuvas de verão) para o norte, com mais chuva no ES; em Linhares, 65% dos anos secos tiveram El Niño.

## Os períodos

- **Primavera:** outubro a dezembro, comparada com o índice de OND do mesmo ano.
- **Verão:** janeiro a março, comparado com o índice de JFM.
- **Ano hidrológico:** outubro a setembro, rotulado como "2015/16". Junta a estação chuvosa inteira com o período seco que vem depois, e por isso mostra melhor as secas de vários meses do que o ano civil.

## Extremos: os índices ETCCDI e o ClimDex

O total de chuva não conta tudo: um ano pode ter o total na média e um veranico longo. O **ETCCDI** (grupo de especialistas da OMM em índices de mudança climática) padronizou índices de extremos, calculados pelo software **ClimDex**. O projeto usa:

| Índice | O que mede | Por que importa |
|---|---|---|
| **Rx1day** | a maior chuva em um dia | enchentes repentinas |
| **Rx5day** | a maior chuva em 5 dias seguidos | cheias de rio e deslizamentos, que dependem do solo encharcado |
| **R20mm** | dias com 20 mm ou mais | chuva forte, comparável com outros estudos |
| **R50mm** | dias com 50 mm ou mais | limiar ligado a enchentes e deslizamentos |
| **CDD** | a maior sequência de dias com menos de 1 mm | estiagem, veranico |

### As regras do ClimDex para falhas

Um extremo calculado sobre dados incompletos engana: um dia sem registro pode esconder o temporal do ano. As regras adotadas (revisão de 16/12/2026 da ADR 0008):

- **dia válido** só com todas as horas (as estações costumam falhar justamente nos temporais);
- **um dia em falha encerra a sequência seca**: não se sabe se choveu nele;
- **período válido** sem nenhum mês com mais de 3 dias em falha e, no ano hidrológico, com no máximo 15.

A maior chuva em um dia da série: **Alfredo Chaves, 30/11/2012, 281,8 mm**, um temporal real, com dois picos de 42,6 e 67 mm por hora.

### O temporal e a chuva que insiste

O Rx1day e o Rx5day contam histórias diferentes. Em Alfredo Chaves, em 30/11/2012, um único dia respondeu por 97% da chuva dos 5 dias. Em Vitória, de 27 a 31/10/2009, foram **563,6 mm em 5 dias**, o maior valor da série, e o dia mais chuvoso respondeu por só 34%.

**Um índice não é uma lista de recordes.** As chuvas de dezembro de 2013, que deixaram 464,0 mm em 5 dias em Santa Teresa, não aparecem no ranking anual, porque o ano hidrológico 2013/14 tem falhas demais para ser comparado com os outros. A regra de validade serve para comparar anos; para dizer "a maior chuva desde...", é preciso uma lista de eventos à parte.

> **Mês seco não é estiagem longa.** A previsão para a maior sequência seca de Vitória na primavera de 2023, um mês muito seco, foi de 40 dias; a conta à mão deu 12. Pouca chuva distribuída em dias espalhados quebra as sequências.

## A estatística da análise

Com cerca de 20 primaveras e 20 verões, e só 5 de El Niño em cada estação, a estatística tem de ser cuidadosa.

- **Distribuições, e não só médias:** cada estação chuvosa aparece como um ponto, com a mediana de cada fase.
- **Correlação de Spearman:** mede se uma variável sobe ou desce junto com o índice, usando as **posições** (postos) dos valores, e não os valores. Resiste a extremos como 2015/16 e não supõe uma relação em linha reta.
- **Teste de permutação:** se a fase não tivesse nada a ver com a chuva, os rótulos "El Niño" e "La Niña" poderiam ser trocados à vontade. O teste embaralha os rótulos 10.000 vezes e conta quantas vezes o acaso produz uma diferença tão grande quanto a real. Esse é o **p-valor**. O teste não supõe distribuição normal.
- **Tamanho do efeito:** o p-valor diz se a diferença pode ser acaso; o **delta de Cliff** diz quão grande ela é, de −1 a +1 (+1: todo ano de El Niño acima de todo ano de La Niña; 0: grupos misturados).
- **Muitos testes, muitos falsos positivos:** com 50 testes e p < 0,05, uns 2 ou 3 dariam "significativos" por puro acaso. A correção de **Benjamini-Hochberg** ajusta os p-valores (o **q**) para controlar a taxa de falsas descobertas.
- **Poder estatístico:** com 20 anos, um Spearman só tem p < 0,05 acima de 0,45; depois da correção, perto de 0,7. Uma amostra pequena pode não detectar um efeito real.
- **Robustez:** repetir tudo sem o episódio mais forte (2015/16) e com o ONI.

## O resultado

O [notebook 03](../../notebooks/03-secas-chuvas-intensas-enso.ipynb) mostrou ([revisão de 18/12/2026](../decisoes/0008-analise-el-nino-la-nina.md#revisão-18122026-resultados-da-análise)):

- **Nenhum teste passou na correção** (menor q: 0,17).
- Mas o **sinal é coerente**: 45 das 50 correlações apontam para "mais seco com El Niño" (menos chuva, menos dias de chuva forte, veranicos mais longos), na primavera e no verão. No estado, a mediana das primaveras de El Niño ficou 44 pontos percentuais abaixo da das de La Niña.
- **A inversão entre a primavera e o verão não apareceu** nestes 20 anos.
- **2015/16 pesa:** sem ele, a diferença da primavera no estado cai pela metade.
- **Os mais robustos:** veranicos mais longos na primavera do Norte (ρ = 0,58) e do Sul (ρ = 0,60) e menos dias acima de 50 mm no verão da Central (ρ = −0,63).
- **Ciclos:** o ano hidrológico mais seco foi 2015/16 (−47%), no meio de três anos secos seguidos (2014/15 a 2016/17, a crise hídrica).

## Como comunicar

A decisão de comunicação da ADR 0008 vale para qualquer apresentação do resultado:

- **"Associação", e não "causa"**; **"variabilidade", e não "tendência"**.
- **Sinal de atenção, e não previsão:** o resultado diz o que aconteceu nos episódios de 2006 a 2026, e não o que vai acontecer no verão de 2026/27.
- **Falta de evidência não é evidência de ausência:** "não significativo" quer dizer que 20 anos não bastam para afirmar, e não que o efeito não existe.

> **Para fixar.** As previsões antes de rodar foram: 70% dos testes passariam na correção, e as primaveras e os verões de El Niño seriam mais chuvosos. O que deu errado em cada uma?
>
> *Resposta:* nenhum teste passou, porque 5 episódios por estação dão pouco poder estatístico. E o sinal foi de seca, porque o ES está na faixa de transição, mais perto do comportamento do Norte e do Nordeste do que do Sul nos episódios desta série.
