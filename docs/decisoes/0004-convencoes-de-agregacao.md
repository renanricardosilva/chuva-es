# 0004 — Convenções de agregação das medições

- **Data:** 2026-11-22
- **Status:** aceita; complementada em 2026-12-10 pela validação cruzada dos métodos de preenchimento (ver [Revisão](#revisão-10122026-validação-cruzada-dos-métodos-de-preenchimento)); em 2026-12-18, pelo teste de machine learning (ver [Revisão](#revisão-18122026-machine-learning-no-preenchimento)); em 2026-12-26, pela temperatura e pelo climograma (ver [Revisão](#revisão-26122026-a-temperatura-e-o-climograma))
- **Relação:** complementa a [ADR 0003](0003-modelo-de-dados.md); baseada nos achados da [validação do banco](../validacao-a612.md); implementada nas views de `sql/04_views.sql` (#30)

## Contexto

O banco guarda medições **horárias**, em **UTC**, por **estação** (ADR 0003). O painel precisa de outra escala: totais e médias por dia, mês e ano, e por **região** (micro e macrorregião). As regras dessa passagem estavam espalhadas (notebook, validação, decisões em conversa) ou ainda não tinham sido tomadas.

Três achados anteriores pesam na decisão:

- **Fuso:** a validação (#27) mostrou que agrupar os meses em UTC, como fazia o notebook, muda o total de 18 dos 60 meses da A612 (até ±11,8 mm), porque a chuva das 21h à meia-noite do horário local cai no dia seguinte em UTC.
- **Falhas frequentes e de naturezas diferentes:** há anos com falhas em quase toda a rede (2020), falhas só do pluviômetro (A615 em 2021) e falhas crônicas (A631 desde 2024). Como a ausência é gravada como nulo e a soma ignora os nulos, **um período incompleto parece mais seco do que foi**.
- **Rede esparsa e heterogênea:** 13 estações para cerca de 46 mil km², distribuídas de forma desigual entre as regiões, que também têm tamanhos diferentes. A Metropolitana tem estações a cerca de 10 km umas das outras; o Norte é grande e tem poucas.

## Decisão

1. **Fuso:** toda agregação temporal usa o **horário de Vitória** (`America/Sao_Paulo`). O UTC é só a forma de guardar o dado. As consultas de `sql/validacao.sql` continuam em UTC de propósito, porque reproduzem o notebook.
2. **Dia:** **calendário civil**, da meia-noite às 23h59 do horário local.
3. **Variável:** a agregação segue a coluna `agregacao` da `dim_variavel`: **soma** para a precipitação e **média** para a temperatura do ar.
4. **Completude do mês**, por estação e **por variável** (as falhas podem atingir só um sensor): fração das horas do mês com registro.
   - ≥ 90%: **válido**;
   - de 75% a 90%: **válido, baixa confiança** (sinalizado);
   - < 75%: **excluído**.

   O critério é aplicado aos valores exatos, sem arredondamento, como no notebook de exploração.
5. **Ano:** o total anual é a soma dos meses válidos. O ano é **completo** só com os 12 meses válidos; com menos, o valor aparece **sinalizado** como incompleto, com o número de meses válidos, e deve ser lido como um valor mínimo.
6. **Climatologia mensal da estação** (a chuva média de cada mês do calendário): média dos totais dos meses válidos daquele mês. A estação só entra na climatologia de um mês se tiver **pelo menos 5 anos válidos** daquele mês.
7. **Climatologia regional** (micro e macrorregião), em **duas etapas**:
   1. calcula-se a climatologia de cada estação (item 6);
   2. a climatologia da região é a **média simples** das climatologias das estações da região que atingiram o mínimo de anos.

   Cada estação pertence à região do município em que está (consulta espacial da #25). Com as duas etapas, a falha de uma estação num ano reduz o número de anos dela, mas **não muda quais estações compõem a média** daquele mês.
8. **Transparência:** todo valor agregado vem acompanhado do que o sustenta: número de **anos** e de **estações** usados e, quando couber, a completude. O painel mostra essas informações.

## Alternativas consideradas

- **Agrupar em UTC**, como no notebook: descartado, porque desloca para o dia e o mês seguintes a chuva do começo da noite (achado da #27).
- **Dia pluviométrico** (das 9h às 9h do horário local, ou de 12 a 12 UTC), convenção das leituras de pluviômetros convencionais e de boa parte da literatura técnica: dá comparabilidade com redes manuais, mas é menos intuitivo para o público e para cruzamentos com dados administrativos, que usam o dia civil. Como o dado horário está guardado, essa agregação pode ser produzida depois, se for necessária.
- **Critério de completude único e mais rígido** (só ≥ 90%): excluiria muitos meses numa rede com falhas frequentes. A faixa de baixa confiança preserva os dados e deixa a incerteza visível.
- **Mínimo de 10 anos por estação na climatologia:** mais robusto, mas, antes da série histórica completa (#29), excluiria quase todas as estações. Fica para reavaliação com a série de 2006 a 2026.
- **Média regional direta, mês a mês** (média das estações com dado em cada mês): a composição da média muda quando uma estação falha, o que puxa o valor da região para as estações que funcionaram naquele mês.
- **Preenchimento de falhas e ponderação espacial** (inverso da distância, polígonos de Thiessen, krigagem): o inverso da distância foi proposto e é adequado em parte da rede. Foi adiado porque a rede é esparsa, a distância não considera o relevo e os valores estimados exigiriam validação cruzada e sinalização. É candidato para a história de usuário 1, que compara anos específicos e precisa de cada mês, e não só das médias.
- **Um método diferente por região**, conforme a densidade da rede e o tamanho da região: a heterogeneidade é real, mas regiões calculadas de formas diferentes deixariam de ser comparáveis entre si no painel. No MVP, adota-se um método único, com indicadores de qualidade por região.

## Consequências

- As views da #30 implementam estas regras; o Power BI consome números já agregados, sem refazer as regras em DAX.
- Os números do painel diferem dos do notebook de exploração (que usa meses em UTC). A diferença está explicada em `docs/validacao-a612.md`.
- Regiões com poucas estações terão climatologias que dependem de uma ou duas delas; o número de estações exibido deixa isso claro.
- Antes da carga da série histórica (#29), com dados só de 2019 a out/2026, algumas estações podem não alcançar os 5 anos válidos em certos meses e ficar de fora temporariamente da climatologia.
- **Evoluções previstas:**
  - preenchimento de falhas pelas estações vizinhas, com validação cruzada (história 1);
  - métodos regionais adaptados à densidade da rede, com a comparabilidade discutida;
  - consideração do relevo;
  - produtos que combinam satélite e estações (por exemplo, o MERGE, do CPTEC/INPE) para uma estimativa contínua da chuva no território;
  - critério de completude diária, quando houver uso para totais diários (como o acompanhamento das últimas 24 horas);
  - reavaliação do mínimo de 5 para 10 anos com a série completa.

## Revisão (10/12/2026): validação cruzada dos métodos de preenchimento

### O que mudou

Entre as evoluções previstas estava o preenchimento de falhas pelas estações vizinhas, com validação cruzada. O experimento da #64 ([`notebooks/02-validacao-cruzada-preenchimento.ipynb`](../../notebooks/02-validacao-cruzada-preenchimento.ipynb)) comparou quatro métodos: cada mês válido e não suspeito de cada estação foi escondido e estimado pelas outras estações com dado naquele mês (2.171 testes, de 2006 a out/2026). A média da estação testada foi recalculada sem o mês escondido, para que o método não usasse a resposta (vazamento).

### Resultado

| Método | RMSE (mm) | MAE (mm) | Viés (mm) | Ganho sobre a climatologia |
|---|---|---|---|---|
| Climatologia (a média da estação no mês) | 87,5 | 61,1 | 0,0 | — |
| IDW (inverso do quadrado da distância) | 55,6 | 37,8 | +2,3 | 36% |
| Razão normal (estações da mesma macrorregião) | 61,5 | 41,0 | −2,0 | 30% |
| Ponderação regional (as 3 estações mais próximas) | 56,0 | 37,1 | −1,0 | 36% |

- **Os períodos se invertem:** no chuvoso (outubro a março), o IDW vence (ganho de 40%, contra 37% da ponderação regional); no seco (abril a setembro), a ponderação regional vence (29%, contra 22% do IDW).
- **O IDW tem viés regional:** superestima a Central em 10 mm e a Norte em 6 mm por mês, as macrorregiões mais secas. As razões ficam entre −3 e 0 mm em todas as macrorregiões.
- A climatologia não tem viés, mas tem o maior erro: ela não acompanha os anos que fogem do normal, como 2015.

### Decisão

1. Quando o preenchimento de falhas for implementado, o método será a **ponderação regional**: a média da estação naquele mês do calendário multiplicada pela anomalia média (chuva ÷ média do mês) das 3 estações mais próximas com dado no mês.
2. Os meses preenchidos serão sinalizados e nunca substituirão um valor medido.
3. Por ora, nada muda nas views: as regras de completude e de climatologia desta ADR continuam valendo.

### Alternativas consideradas

- **IDW:** tem o menor RMSE geral, por 0,5 mm, mas o viés regional torna as regiões secas sistematicamente mais chuvosas, que é o erro mais perigoso para o monitoramento de estiagem.
- **Regra por período** (IDW no chuvoso, ponderação regional no seco): RMSE de cerca de 54 mm, um ganho de cerca de 1,4 mm, medido com os mesmos dados usados para escolher a regra (portanto otimista) e com uma regra a mais para manter.
- **Um método por região:** as diferenças entre os métodos em cada região são pequenas, e escolher o melhor de cada uma olhando os mesmos testes arrisca premiar a sorte da amostra.
- **Aprendizado de máquina:** em teste na #89, com a mesma estrutura de validação e um ano inteiro deixado de fora a cada rodada. *(Resultado: empate; ver a revisão de 18/12/2026.)*

### Limites

- Cada teste esconde **uma** estação por vez; falhas reais costumam atingir várias estações no mesmo período (2020, por exemplo), e o erro nesses casos seria maior.
- O experimento é **mensal**; os resultados não valem automaticamente para totais diários.
- A rede tem 13 estações, de 24 a 313 km de distância entre si, e as de série curta (Ecoporanga, 67 testes) têm métricas menos confiáveis.
- O empate entre o IDW e a ponderação regional não passou por um teste de significância.

## Revisão (18/12/2026): machine learning no preenchimento

### O que mudou

O [notebook 04](../../notebooks/04-machine-learning-preenchimento.ipynb) (#89) testou um modelo de *gradient boosting* (`HistGradientBoostingRegressor`, do scikit-learn) contra os métodos da revisão anterior. O modelo estima a anomalia do mês que falta a partir das anomalias das vizinhas e das distâncias até elas, das médias da região e do IDW, do mês do ano e da estação, e a converte em mm pela média da estação.

A validação deixa **um ano inteiro de fora** a cada rodada (21 rodadas, 2.178 testes): o modelo treina com os outros anos e estima o ano escondido, sem ver nenhum mês dele. As médias seguem o uso real: a da estação estimada sai sem o próprio ano, e as das vizinhas ficam com a série inteira, menos o ano de teste nas linhas de treino. Os métodos de referência foram recalculados nos mesmos testes e reproduzem o notebook 02. Os hiperparâmetros foram fixados antes de rodar. A diferença de RMSE ganhou um intervalo de 95% reamostrando os anos (2.000 vezes).

### Resultado

| Método | RMSE (mm) | Viés (mm) | Ganho sobre a climatologia |
|---|---|---|---|
| Climatologia | 87,4 | 0,0 | — |
| IDW | 55,6 | +2,3 | 36% |
| Razão normal (macrorregião) | 61,6 | −2,0 | 30% |
| **Ponderação regional** | **56,1** | −1,0 | 36% |
| Gradient boosting | 56,5 | −0,6 | 35% |

- **Empate:** o modelo erra 0,4 mm a mais que a ponderação regional, com intervalo de 95% de −1,6 a +2,4 mm. No período chuvoso, 1,1 mm a mais (−1,8 a +4,0); no seco, 1,0 mm a menos (−2,5 a +0,4). Nenhuma diferença passa do acaso.
- O modelo não tem viés regional (de −2,2 a +0,4 mm por macrorregião), como a ponderação regional.
- **Lição de método:** a primeira execução tirava o ano de teste também das médias das vizinhas, mais rígido que o uso real. A ponderação regional foi a 58,4 mm, e o modelo pareceu ganhar por 5,4%. A conferência com o notebook 02 mostrou o erro, corrigido antes da conclusão.

### Decisão

A **ponderação regional continua sendo o método** de preenchimento (decisão 1 da revisão de 10/12/2026). O modelo não erra menos e traz custos: uma dependência nova, um treino a refazer sempre que a rede muda e uma estimativa mais difícil de explicar a quem usa o dado.

### Alternativas consideradas

- **Adotar o modelo no período seco**, onde ele erra 2,6% menos: a diferença não passa do acaso e exigiria manter dois métodos.
- **Ajustar os hiperparâmetros:** exigiria validação aninhada e dificilmente mudaria o empate, porque o modelo já recebe a ponderação regional como variável e não encontra correção que se repita.

### Evolução prevista

O machine learning tem espaço quando recebe **informação que os métodos clássicos não usam**: chuva estimada por satélite (CHIRPS, GPM IMERG), reanálise (ERA5) e relevo. Um teste com essas variáveis é a evolução natural desta revisão.

## Revisão (26/12/2026): a temperatura e o climograma

### Decisão

1. **A temperatura segue as mesmas regras da chuva** (itens 1 a 8): média das horas do mês no horário de Vitória, completude da própria temperatura, mínimo de 5 anos por estação, região como média das estações e estado como média das macrorregiões ([ADR 0005](0005-media-estadual.md)).
2. **O climograma usa a escala fixa de 2 mm para 1 °C**, como nos diagramas de Walter e Lieth. O segundo eixo deixa de ser arbitrário: a posição da linha sobre as colunas mostra os meses secos.
3. **Mês seco:** chuva, em mm, até o dobro da temperatura, em °C (critério de Bagnouls e Gaussen). É uma regra prática, e não um balanço hídrico.
4. **A Metropolitana entra como as outras regiões, com aviso na figura e no catálogo.** Ela junta estações de 9 a 976 m de altitude: em janeiro, 26,4 °C no litoral e 20,5 °C na Central Serrana. A média (24,2 °C) não descreve nenhum dos dois; para isso, há o nível de microrregião.
5. **Nenhum mês é retirado por destoar das outras estações.** Afonso Cláudio ficou 7,2 °C acima do padrão da rede em janeiro de 2012 e 2,9 °C em fevereiro. A investigação e a regra, se houver, ficam para a #142.

### O que foi conferido

- **A regra das 75% das horas serve para a temperatura?** A dúvida era específica dela: se faltam mais horas da madrugada, a média sobe, mesmo sem calor. Pelo perfil de 24 horas de cada estação, o efeito estimado passa de 0,5 °C em 3 dos 2.248 meses válidos e não passa de 0,1 °C na média de vários anos.
- **Efeito de manter Afonso Cláudio como está:** +0,4 °C no janeiro da estação e +0,02 °C no do estado. Nenhum mês seco muda.
- **Cálculo independente:** a partir dos arquivos do INMET, em Python, a chuva e a temperatura das 4 macrorregiões e do estado são iguais às do banco nos 12 meses, na casa decimal publicada.

### Alternativas consideradas

- **Média compensada**, a das estações convencionais do INMET, que combina as leituras das 9h e das 21h com a máxima e a mínima do dia: existe para quando não há registro de hora em hora. Com 24 medidas por dia, a média simples é mais direta. Por isso, os valores daqui não são diretamente comparáveis às normais do INMET.
- **Deixar a Metropolitana sem temperatura:** evitaria a média enganosa, mas o estado também ficaria sem valor (ADR 0005).
- **Retirar o mês que se afasta mais de 2,5 °C das outras estações:** tiraria só os dois meses de Afonso Cláudio, mas o limite foi escolhido olhando estes mesmos dados.

### Referências

- BAGNOULS, F.; GAUSSEN, H. Saison sèche et indice xérothermique. *Bulletin de la Société d'Histoire Naturelle de Toulouse*, v. 88, p. 193–239, 1953.
- WALTER, H.; LIETH, H. *Klimadiagramm-Weltatlas*. Jena: Gustav Fischer, 1960.
- EMBRAPA CLIMA TEMPERADO. Temperatura média do ar: métodos de cálculo. Disponível em: <https://agromet.cpact.embrapa.br/tab/formula.pdf>. Acesso em: 26 dez. 2026.
