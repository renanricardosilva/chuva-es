# Retrospectiva — Sprint 7: A chuva e o Pacífico

- **Período:** 14/12/2026 a 19/12/2026 (6 dias de trabalho, com folga no domingo)
- **Objetivo:** testar se os ciclos de seca e de chuva intensa no ES acompanham o El Niño e a La Niña, e se o aprendizado de máquina preenche falhas melhor que a ponderação regional
- **Resultado:** objetivo atingido nas duas partes, com todo o compromisso entregue (49 pontos, incluindo a issue acrescentada na quinta); do desafio, a apostila do projeto (#107) foi feita no fechamento

## Revisão: o que foi entregue

- **Método da análise** (#96, ADR 0008): desde fevereiro de 2026, o índice oficial do El Niño no CPC/NOAA é o **RONI**, e não mais o ONI; a fase de cada trimestre segue a regra oficial dos episódios (5 trimestres seguidos além de ±0,5 °C); a primavera (out a dez) e o verão (jan a mar) são analisados separados, porque a literatura indica que o efeito pode se inverter entre eles; os extremos seguem o padrão ETCCDI/ClimDex.
- **RONI e ONI no banco** (#97): tabelas genéricas de índices climáticos, com 922 trimestres de cada índice (1950 a 2026); 11 de 12 valores conferidos iguais às tabelas do CPC (a diferença é de arredondamento).
- **Série anual e sazonal com as fases** (#98): o estado tem 20 verões, 19 primaveras e 19 anos hidrológicos completos; pelo RONI, 6 episódios de El Niño e 10 de La Niña desde 2006.
- **Chuva diária e índices de extremos** (#99): 74.568 dias-estação, 85% com todas as horas; regras do ClimDex para dias e períodos em falha; maior chuva em um dia da série: Alfredo Chaves, 30/11/2012, 281,8 mm.
- **Série atualizada com novembro de 2026** (#109, acrescentada na quinta): 3.594.480 medições; o último dia do ano corrente fica com 21 horas até a carga seguinte, por causa do horário em UTC; rotina de atualização mensal documentada. No caminho, um **defeito do painel** foi descoberto e corrigido: desde 12/12, o Power BI não encontrava a view materializada (revisão da ADR 0007).
- **Notebook do El Niño e da La Niña** (#100): **sinal coerente de seca com El Niño** (45 de 50 correlações), mas **estatisticamente frágil**: nenhum teste passa na correção para múltiplos testes, e parte do sinal vem de 2015/16. Os resultados mais robustos: veranicos mais longos na primavera do Norte e menos dias de chuva acima de 50 mm no verão da Central.
- **Machine learning no preenchimento** (#89): gradient boosting contra a ponderação regional, deixando um ano inteiro de fora a cada rodada: **empate** (56,5 contra 56,1 mm de RMSE, intervalo de 95% incluindo o zero). A ponderação regional continua sendo o método (revisão da ADR 0004).
- **Resultados na ADR 0008 e no README** (#101), com a decisão de comunicar o achado como **sinal de atenção, e não previsão**.
- **Fechamento** (#102): receita do README testada do zero em 19/12, igual ao banco principal em 19 conferências (as 12 da Sprint 6 e 7 novas); retrospectiva, velocidade e as regras novas do fechamento no `docs/processo.md`; portfólio atualizado.
- **Apostila do projeto, 1ª edição** (#107, desafio): conceitos, padrões, decisões e motivos, em `docs/apostila/`.
- **Fora do planejado:** a #112 no backlog (tirar do painel as tabelas que nenhum visual usa).
- **Não iniciado:** a identidade visual da plataforma (#83 e #84) e a validação com usuários da SEAMA (#103).

## As promessas da Sprint 6

1. **Avaliar ao fim de cada dia se os pontos condiziam com o trabalho, com um comentário em cada issue:** cumprida em todas as issues. A calibração deu uma noção melhor para as próximas projeções.
2. **Fechar o QGIS antes de qualquer comando do Git que troca arquivos:** cumprida, sem nenhum aviso de "Project Has Changed on Disk".

## Velocidade

- **Planejado:** 43 pontos de compromisso + 13 de desafio; 46 + 21 depois das mudanças de quarta (fechamento reestimado de 5 para 8 e apostila no desafio); 49 depois da issue de novembro, na quinta.
- **Entregue:** 49 pontos, todo o compromisso, em 6 sessões: **8,2 pontos por sessão**, perto dos 8,4 da Sprint 6. Do desafio, a apostila (8).
- **Por sessão:** segunda 6 (A1 e A2), terça 5 (A3), quarta 8 (A4), quinta 11 (#109 e A5), sexta 11 (B e A6), sábado 8 (fechamento) + 8 (apostila).
- **Escopo:** pela terceira sprint seguida, o trabalho acrescentado virou issue (#109 no compromisso e #112 no backlog).

### Calibração (estimado × percebido)

| Issue | Estimado | Percebido | Motivo |
|---|---|---|---|
| #96 A1 ADR 0008 | 3 | 3 | Pesquisa e decisões no tamanho previsto |
| #97 A2 RONI e ONI | 3 | 3 | Carga simples, conferência com o CPC |
| #98 A3 Série sazonal | 5 | 5 | Técnica das ilhas e conferências |
| #99 A4 Chuva diária e extremos | 8 | 8 | Regras do ClimDex, horário de verão, casos conferidos à mão |
| #109 Novembro de 2026 | 3 | 5 | Revelou o defeito do painel e a borda do UTC |
| #100 A5 Notebook 03 | 8 | 5 | Views prontas e método decidido |
| #89 B Machine learning | 8 | 5 | Estrutura do notebook 02 pronta; uma rodada de correção |
| #101 A6 Resultados | 3 | 1 | A conclusão já estava escrita |

O padrão é claro: **as issues de dados e banco bateram com a estimativa, e as de análise saíram abaixo**. Nas de análise, o código foi escrito e testado pelo assistente, e o esforço do PO foi revisar e decidir; o poker não separava esses dois esforços.

## O que funcionou

- **A calibração diária:** com o registro em cada issue, o padrão acima apareceu no meio da sprint, e não só no sábado.
- **Testes e previsões:** os dados sintéticos com efeito plantado validaram os notebooks antes da execução real; as previsões erradas (o El Niño traria mais chuva; o machine learning ganharia) foram os melhores momentos de aprendizado.
- **Conferir a referência:** a comparação com o notebook 02 pegou o erro de desenho da B, que fazia o modelo parecer 5,4% melhor.
- **O modo gerente:** branches, commits, PRs e merges feitos pelo assistente, com o PO decidindo e revisando, deixaram as sessões focadas nos resultados.

## O que travou

- **Um defeito escondido desde a Sprint 6:** o painel não atualizava desde 12/12, porque a #92 mediu o desempenho no `psql` e no QGIS, mas não atualizou o painel. Os dados guardados no arquivo esconderam o problema até a carga de novembro.
- **Um erro de desenho na B:** tirar o ano de teste também das médias das vizinhas era mais rígido que o uso real e prejudicava a referência. Custou uma rodada.
- **Estimativas das análises acima do esforço real** (ver a calibração).

## O que aprendi

- **Machine learning:** gradient boosting, validação deixando um ano inteiro de fora, vazamento de dados, hiperparâmetros fixados antes de rodar, perda ponderada e intervalo por reamostragem (*bootstrap*); e a lição de que um modelo novo só vence de verdade contra a referência no seu melhor.
- **Climatologia e estudos:** o RONI e por que ele substituiu o ONI; os episódios oficiais; a faixa de transição do Sudeste, entre o Sul chuvoso e o Norte e o Nordeste secos no El Niño; a hipótese de inversão entre a primavera e o verão; os índices ETCCDI e as regras do ClimDex; o ano hidrológico.
- **Estatística:** Spearman, teste de permutação, delta de Cliff, correção de Benjamini-Hochberg, poder estatístico e a diferença entre falta de evidência e evidência de ausência.
- **Dados do INMET:** os registros em UTC e o último dia incompleto; o defeito no pluviômetro de Afonso Cláudio, visto na proporção de horas sem chuva e sem temperatura.

## Impacto no plano

- **Análises complementares concluídas:** a chuva com o El Niño e a La Niña e o teste de machine learning no preenchimento de falhas.
- **Candidatos para a Sprint 8:** a identidade visual da plataforma de painéis (#83 e #84); o climograma; a remoção das tabelas sem uso do painel (#112); a primavera de 2026 na análise do El Niño, com dezembro e o RONI de OND; o índice Rx5day; a validação com usuários da SEAMA (#103).

## O que vou mudar na próxima sprint

- **Estimar o esforço da dupla e registrar o tempo do PO à parte:** o poker continua votando o tamanho do trabalho; na calibração do fim do dia, o comentário passa a trazer também o tempo que o PO gastou, como *"estimado 8 · percebido 5 · PO: 40 min"*. Assim fica visível quanto do trabalho foi revisão e decisão.
- **Conferir a referência e o painel:** antes de declarar que algo novo venceu, conferir que a referência reproduz o resultado conhecido; depois de mudar uma view usada pelo painel, atualizar o painel na conferência.
- **Fixar as versões das dependências** no `requirements.txt`, com as versões instaladas no ambiente, como pede a definição de pronto.
