# 5. Preenchimento de falhas

## O problema

Uma estação falhou em março. Quanto choveu lá? As vizinhas registraram, e a própria estação tem a sua climatologia. **Preencher uma falha** é estimar o valor que falta a partir dessas informações. O projeto ainda não preenche falhas nas views, mas já escolheu o método, para quando fizer ([ADR 0004](../decisoes/0004-convencoes-de-agregacao.md#revisão-10122026-validação-cruzada-dos-métodos-de-preenchimento)). Os meses preenchidos serão sinalizados e nunca substituirão um valor medido.

## Os métodos clássicos

| Método | Como estima | Ideia |
|---|---|---|
| **Climatologia** | a média da própria estação naquele mês | a base ingênua: "choveu o normal" |
| **IDW** (inverso da distância ponderado) | a média das chuvas das vizinhas, com peso 1/d² | quem está perto pesa mais |
| **Razão normal** | a anomalia média das estações da mesma macrorregião × a média da estação | a região sobe e desce junta |
| **Ponderação regional** (Tucci) | a anomalia média das **3 estações mais próximas** × a média da estação | as vizinhas dizem se o mês foi seco ou chuvoso; a estação diz quanto é o normal dela |

A ponderação regional e a razão normal trabalham com **anomalias** (capítulo 4), e não com mm: uma vizinha na serra e outra no litoral chovem quantidades diferentes, mas costumam ter meses secos e chuvosos ao mesmo tempo.

## Validação cruzada: esconder para medir

Como saber qual método erra menos, se o valor verdadeiro de uma falha é desconhecido? **Escondendo valores conhecidos.** A **validação cruzada** tira da base um mês que foi medido, estima esse mês com cada método e compara com o valor real. Repetido milhares de vezes, dá o erro típico de cada método.

O [notebook 02](../../notebooks/02-validacao-cruzada-preenchimento.ipynb) escondeu 2.171 meses, um de cada vez.

### As métricas

- **Viés:** a média de (estimado − observado). Diz se o método erra sistematicamente para cima ou para baixo.
- **MAE** (erro absoluto médio): a média do tamanho dos erros, em mm.
- **RMSE** (raiz do erro quadrático médio): como o MAE, mas pune mais os erros grandes. É a métrica principal.
- **Ganho sobre a climatologia:** quanto o método reduz o RMSE da base ingênua.

### O resultado

| Método | RMSE (mm) | Viés (mm) |
|---|---|---|
| Climatologia | 87,5 | 0,0 |
| IDW | 55,6 | +2,3 |
| Razão normal (macrorregião) | 61,5 | −2,0 |
| **Ponderação regional** | **56,0** | −1,0 |

A climatologia **não tem viés, mas tem o maior erro**. Ela não acompanha os anos fora do normal, como 2015. **Não ter viés não é ser preciso.**

O IDW teve o menor erro geral, por 0,5 mm, mas superestima a Central em 10 mm e a Norte em 6 mm por mês, as regiões mais secas. Para um sistema que monitora estiagem, deixar as regiões secas sistematicamente mais chuvosas é o erro mais perigoso. Por isso a **ponderação regional** foi a escolhida: erro praticamente igual e sem viés regional.

A macrorregião foi a pior das estimativas pelas vizinhas: ela é uma divisão administrativa, e não climática.

## Machine learning: o teste da Sprint 7

O [notebook 04](../../notebooks/04-machine-learning-preenchimento.ipynb) testou se um modelo de *machine learning* estima melhor ([revisão de 18/12/2026](../decisoes/0004-convencoes-de-agregacao.md#revisão-18122026-machine-learning-no-preenchimento)).

### Gradient boosting

O **gradient boosting** soma centenas de **árvores de decisão** pequenas. Cada árvore faz perguntas simples ("a vizinha mais próxima teve anomalia acima de 0,8?") e dá uma estimativa; a árvore seguinte aprende a corrigir o erro das anteriores. O modelo usado foi o `HistGradientBoostingRegressor`, do scikit-learn, que recebeu as anomalias das 3 vizinhas mais próximas e as distâncias até elas, as médias da região e do IDW, o mês do ano e a estação.

### Os cuidados de um teste honesto

- **Deixar um ano inteiro de fora** (*leave-one-year-out*): o modelo treina com 20 anos e estima o ano escondido. Escondendo meses soltos, como no notebook 02, o modelo veria fevereiro e abril ao estimar março, meses parecidos entre si. Isso é **vazamento de dados**: informação do teste chegando ao treino e inflando o resultado.
- **Médias como no uso real:** a média da estação estimada sai sem o próprio ano; as das vizinhas, que existem de fato, ficam com a série inteira.
- **Hiperparâmetros fixados antes de rodar:** ajustá-los olhando o teste daria um ganho otimista.
- **Perda em mm:** o modelo aprende a anomalia, mas cada mês pesa pelo quadrado da média da estação. Sem isso, os meses secos (anomalias enormes sobre médias pequenas) dominariam o treino.
- **Intervalo de confiança por *bootstrap*:** a diferença de RMSE entre o modelo e a ponderação regional foi recalculada 2.000 vezes, reamostrando os anos com reposição. Se o intervalo de 95% inclui o zero, é empate.

### O resultado: empate

| Método | RMSE (mm) |
|---|---|
| IDW | 55,6 |
| **Ponderação regional** | **56,1** |
| Gradient boosting | 56,5 |

O modelo errou 0,4 mm a mais, com intervalo de 95% de −1,6 a +2,4 mm: **empate**. A ponderação regional continua sendo o método, porque não perde, não precisa ser treinada de novo quando a rede muda e é fácil de explicar.

**Por que o modelo não ganhou:** ele recebe a própria ponderação regional como variável. Para vencê-la, precisaria achar uma correção que se repete (um viés por estação, por mês), e as razões já não têm esse viés. O machine learning ganha quando recebe **informação nova**, que os métodos clássicos não usam: chuva estimada por satélite (CHIRPS, GPM IMERG), reanálise (ERA5), relevo.

### A lição de método

Na primeira execução, o modelo pareceu 5,4% melhor, com intervalo fora do zero. O desenho estava errado: tirava o ano de teste também das médias das vizinhas, o que piorava a ponderação regional (58,4 mm, em vez dos 56,0 do notebook 02). A conferência com o resultado conhecido mostrou o erro. **Um modelo novo só vence de verdade se a referência estiver no seu melhor.**

> **Para fixar.** Antes da validação cruzada, a previsão foi: "a média da estação vai vencer, porque é a média". Por que ela perdeu?
>
> *Resposta:* porque a média é ótima para o mês típico, mas o preenchimento importa justamente nos meses atípicos. Ela não tem viés, mas erra muito em anos como 2015, quando todas as vizinhas mostram seca e a média insiste no normal.
