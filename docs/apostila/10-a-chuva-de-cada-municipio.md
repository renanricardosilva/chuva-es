# 10. A chuva de cada município: grade, nuvem e previsão

Este capítulo entrou na Sprint 9. Até aqui, toda a chuva do projeto vinha de estações. Agora entra uma segunda fonte, a **grade**, que cobre o estado inteiro todos os dias. Com ela vieram a coleta automática na nuvem e a comparação com a previsão de um centro oficial ([concepção](../concepcao.md), [ADR 0010](../decisoes/0010-chuva-em-grade-e-previsao.md)).

## O problema

A maioria dos 78 municípios nunca teve uma estação automática do INMET, e o dado das estações chega uma vez por mês. Em novembro de 2026, 4 das 11 estações não tiveram dados suficientes, e a Central e o Norte dependeram de uma estação cada.

## O que é uma chuva em grade

A **grade** divide o território em quadrados, as **células**, e dá um valor de chuva a cada um. O projeto usa o **MERGE**, do CPTEC/INPE (Rozante et al., 2010): uma estimativa de satélite corrigida com pluviômetros.

| | Estação | Grade (MERGE) |
|---|---|---|
| O que é | medição num ponto | estimativa da média de um quadrado de cerca de 10 km |
| Cobertura | 13 pontos | o estado inteiro |
| Período | desde 2006, hora a hora | desde 1998, dia a dia |
| Atualização | mensal, com download manual | diária, automática |
| O dia | civil, de meia-noite a meia-noite | das 10h da véspera às 9h da data, em Vitória |
| Ponto forte | o total num lugar, temporais, recordes | lugares sem estação, comparação entre municípios |

O projeto passou a ter **duas chuvas**, e elas vão discordar. A regra é simples: **todo número diz de qual fonte veio**.

## Da célula ao município

Um município raramente coincide com as células. A chuva dele é a **média das células que o tocam, cada uma com o peso da parte do município que ela cobre**. Piúma, em 18/12/2026:

15,875 × 0,2035 + 15,625 × 0,7442 + 11,5 × 0,0523 = **15,46 mm**

São só 3 células, e uma delas decide quase tudo. Num município pequeno, o resultado depende mais da sorte de uma célula do que num grande.

Nas regiões e no estado, a média é **pela área**. É diferente da regra das estações, em que as quatro macrorregiões pesam o mesmo (capítulo 4). O motivo: 13 estações não sustentam uma média pela área, e uma grade completa sustenta.

## Quanto confiar

Antes de publicar qualquer mapa, a grade foi comparada com as 13 estações, em 63.812 dias ([notebook 06](../../notebooks/06-merge-contra-estacoes.ipynb)):

- **Ela acompanha, mas marca menos:** 20% a menos em média.
- **Ela acerta o sinal:** concorda com a estação em 88% dos meses sobre estar acima ou abaixo do normal.
- **Ela ameniza os temporais:** dos dias com 50 mm ou mais na estação, passa de 50 mm em 48%.
- **Sem pluviômetro por perto, piora:** a correlação diária cai de 0,92 para 0,76.

### Por que não corrigir os 20%?

O desvio muda de 12% a 27% conforme a estação. Uma correção única erraria em quase todo lugar. A decisão foi publicar **o valor do INPE, com o erro ao lado**, e dar destaque à comparação com o normal **da própria grade** (1998 a 2025). Se a grade erra sempre para o mesmo lado, o erro está nos dois termos da comparação e pesa menos no resultado.

### A validação não é independente

O INMET alimenta o MERGE. Comparar a grade com as estações que a corrigiram mostra um acerto maior que o real. Não há como separar tudo, porque o arquivo diz **quantas** estações a célula usou, e não **quais**. O limite fica escrito ao lado do resultado.

## Quantos dias choveu, e não só quanto

Em novembro de 2026, o total de Vitória foi igual ao normal. A memória de quem mora lá dizia outra coisa: choveu por muitos dias. Os dados confirmaram: **18 dias com chuva, contra 12 no normal**.

O mesmo volume pode cair de uma vez ou se espalhar pelo mês, e as consequências são diferentes. Desde então, as tabelas trazem as duas medidas. **Dia com chuva** é o que tem 1 mm ou mais, em média, no município. Na região e no estado, o número é a média dos municípios, e por isso pode ser quebrado, como 16,9 dias.

## A nuvem e a coleta automática

| Etapa | Onde | Quando |
|---|---|---|
| Buscar os arquivos do INPE e do ECMWF e recortar o ES | GitHub Actions | todo dia |
| Guardar os recortes e calcular por município (dbt, capítulo 9) | Google Cloud: Storage e BigQuery | depois da coleta |
| Publicar as tabelas finais como [dados abertos](../dados-abertos-grade.md) | página de *releases* do GitHub | se os testes passam |
| Levar ao contrato do banco | `python -m etl.load_grid`, no computador do projeto | quando se quiser |

Quatro ideias sustentam o desenho:

- **Entrar sem chave.** O GitHub mostra ao Google um documento de identidade que vale por pouco tempo e só para este repositório. Não há senha guardada, e o que não existe não vaza. O teste também conferiu o que **tem de falhar**: o acesso fora das permissões foi recusado.
- **Retomar, e não recomeçar.** Cada execução busca só o que falta. O GitHub já iniciou uma coleta quase nove horas depois do marcado, e nada se perdeu.
- **O passado muda.** O INPE regravou quase dois meses de uma vez em 25/11/2026. A coleta compara a impressão digital (*hash*) de cada arquivo e registra o que mudou.
- **Nenhum produto depende da nuvem.** O painel e o boletim leem o contrato no PostgreSQL. Se a nuvem mudar, refaz-se o cálculo, e não os produtos.

## A previsão contra o que choveu

O projeto **não faz previsão nem emite alerta**. Ele guarda a do Centro Europeu (ECMWF), que publica dois modelos abertos: o **IFS**, físico, que resolve as equações da atmosfera, e o **AIFS**, de inteligência artificial, que aprendeu com décadas de dados. Depois, confere o previsto com o que choveu ([notebook 08](../../notebooks/08-previsao-contra-observado.ipynb)).

### Ajudou em relação a quê?

"Errou 3 mm" não diz se a previsão é boa. É preciso uma **referência simples**, e a escolhida foi responder todo dia a chuva média do período. O erro da previsão vira uma porcentagem do erro da referência: abaixo de 100, ela ajudou; acima, a média teria servido melhor.

| Antecedência (macrorregiões, 22/09 a 30/12/2026) | AIFS | IFS |
|---|---|---|
| 1 dia | 47 | 84 |
| 3 dias | 75 | 117 |
| 7 dias | 98 | 289 |

Três cuidados valem mais do que o placar:

1. **Os mesmos dias para todos.** Comparar 1 e 7 dias de antecedência só é justo nas mesmas datas.
2. **Dias vizinhos se parecem.** Cem dias não são cem casos independentes. O intervalo de incerteza sorteia semanas inteiras, e não dias soltos. Com ele, só o AIFS da véspera venceu a média com segurança.
3. **A régua também erra.** Os dois modelos anunciaram 31% de chuva a mais que a grade, na véspera. Como a grade marca 20% a menos que as estações, parte do exagero pode ser dela.

**Cem dias de uma só primavera não dizem qual modelo é melhor no ES.** O que ficou pronto foi o método, para repetir com mais dados.

## Limites

- Uma célula tem cerca de 10 km: um temporal localizado aparece diluído. Em Mimoso do Sul, em 23/03/2024, a grade marcou 127 mm em média no município, bem menos que os 300 mm noticiados.
- A série começa em 1998 e ainda não completa 30 anos. Ela mostra variação, e não tendência.
- O acerto nos municípios sem estação não foi medido.

> **Para fixar (1).** A grade marca menos chuva que as estações. Ela erra mais, em porcentagem, nos meses secos ou nos chuvosos?
>
> *Previsão do PO:* a grade marcaria mais chuva nos meses mais chuvosos.
>
> *Resposta:* ela marca menos em todos, e o desvio quase não depende do volume: 24% a menos nos meses mais secos e 17% nos mais chuvosos. Um erro parecido em todo o ano é mais fácil de explicar do que um que muda de lado.

> **Para fixar (2).** Na primavera de 2026, quem acertou mais a chuva do dia seguinte: o modelo físico (IFS) ou o de inteligência artificial (AIFS)?
>
> *Previsão do PO:* o IFS.
>
> *Resposta:* depende da pergunta. Na **quantidade**, o AIFS errou 0,65 mm por dia a menos, nas macrorregiões. Em dizer **se chove ou não** no município, empate: 73% do IFS e 72% do AIFS. E repetir o dia anterior, sem modelo nenhum, já acertava 68%.
