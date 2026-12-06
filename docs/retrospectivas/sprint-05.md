# Retrospectiva — Sprint 5: O ano em relação à média

- **Período:** 29/11/2026 a 05/12/2026
- **Objetivo:** página 2 do painel, mostrando, para o estado e cada macrorregião, a chuva de um ano escolhido comparada com a média histórica, mês a mês e em percentual (histórias de usuário 1 e 3)
- **Resultado:** objetivo atingido, com todo o compromisso entregue e 8 pontos de desafio

## Revisão: o que foi entregue

- **Método** (#57): ADR 0006, com a série regional ano a ano pelo método das anomalias (Jones e Hulme, 1996): a razão entre a chuva do mês e a média daquele mês em cada estação, a média das razões por macrorregião (mínimo de 1 estação) e a conversão para milímetros pela climatologia regional. A decisão partiu de uma pesquisa na literatura sobre preenchimento de falhas e séries regionais.
- **Nota do PATH** (#63): como usar o `psql` sem o caminho completo, testado em 29/11.
- **Anomalia por estação e por região** (#58): a média das razões é exatamente 1 nas 156 combinações estação × mês; a view regional traz o acumulado do ano comparado com a média dos mesmos meses (função de janela).
- **Notebook** (#47): passa a usar a `read_inmet` do módulo `etl.inmet`; 31 das 32 saídas ficaram idênticas, e a diferença é a coluna `data_hora_utc` a mais.
- **Modelo da página 2** (#59): tabela da anomalia regional e medidas com a trava de escala, região e ano. As colunas calculadas da view passaram a `double precision`, porque os valores `numeric` passavam do limite de dígitos que o Power BI lê.
- **Página 2 funcional** (#60) e **acabamento** (#61): segmentadores, cartões, o mês a mês (colunas e média tracejada, com eixo único) e o acumulado; meses sem dado aparecem vazios; navegação entre as páginas, ⓘ com o método, títulos com o ano e a região e cor da anomalia (âmbar abaixo de −10%, azul acima de +10%). Teste com uma pessoa de fora: leu corretamente que 2026 está acima da média e apontou os meses acima da média, mas não citou o percentual.
- **Fechamento** (#62): receita testada num banco descartável em 05/12, igual ao banco principal em sete números (3.578.640 medições, 2.457 meses, 168 linhas de climatologia, 1.230,0 mm no estado, 1.188 linhas de anomalia, 6 suspeitos e +19% em 2026).
- **Desafio:** controle de qualidade por consistência espacial (#48), com 6 suspeitos em toda a série, todos em estações com falhas do pluviômetro já conhecidas; e o estado calculado com uma macrorregião ausente (#73), que passou de 228 para 240 meses sem mudar os meses que já existiam.
- **Não iniciado:** o experimento de validação cruzada dos métodos de preenchimento de falhas (#64) volta ao backlog.

## As promessas da Sprint 4

1. **Plano por dia:** cumprida. O plano ajudou a saber o que fazer em cada sessão e foi replanejado duas vezes (o dia doente e a sexta sem sessão) sem perder o objetivo.
2. **Daily no início de cada sessão:** cumprida em todas as sessões. Ajudou a relembrar o dia anterior e a me situar no que faltava.

## Velocidade

- **Planejado:** 35 pontos de compromisso + 13 de desafio (#64 e #48).
- **Entregue:** 35 pontos, todo o compromisso, e 8 de desafio (#48 e #73).
- **A hipótese de 7 pontos por dia:** foram 43 pontos em 6 sessões de trabalho, cerca de 7,2 por sessão (6,1 por dia de calendário). A hipótese se confirmou por dia trabalhado.
- **Escopo:** pela primeira vez, o trabalho acrescentado durante a sprint (#73) foi registrado como issue com pontos, depois de duas sprints com escopo ampliado sem reestimativa.

## O que funcionou

- **A daily:** relembrar o dia anterior e ver o que falta deixou cada sessão mais objetiva.
- **A página 2 saiu mais rápida:** o tema já estava montado, e a página 1 serviu de padrão.
- **Pesquisa antes do método:** a literatura sobre séries regionais deu o método (anomalias) e a resposta para as perguntas sobre falhas, em vez de uma escolha arbitrária.
- **Validar no SQL antes do painel:** as consultas de validação, com previsões, encontraram cedo os problemas (os extremos da anomalia, os meses do estado, os tipos de coluna).

## O que travou

- **Doença e outras demandas:** uma tarde e uma noite perdidas por doença e a sexta sem sessão.
- **Tropeços de processo:** no teste da receita, colar todos os comandos de uma vez fez um erro de senha derrubar os passos seguintes, e na segunda tentativa um passo ficou de fora sem ser notado. A receita do README passou a recomendar rodar um comando de cada vez.

## O que aprendi

- **Power BI:** gráfico de colunas e linhas com um eixo só, "mostrar itens sem dados" para não esconder lacunas, formato e título dinâmicos, cor por medida, e que a exibição de tabela não mostra as linhas na ordem da origem.
- **SQL:** funções de janela para o acumulado, `percentile_cont` para a mediana, `double precision` contra `numeric` e o `DROP VIEW` necessário para mudar o tipo de uma coluna.
- **Scrum:** plano por dia, daily e registro do escopo acrescentado.
- **O comportamento das chuvas:** a seca de 2015 (−40% no estado, com a estação chuvosa falhando em novembro e dezembro), a instabilidade das anomalias nos meses secos e a coerência das anomalias na escala do estado.

## Impacto no plano

- **#64** (validação cruzada dos métodos de preenchimento) volta ao backlog, como candidata para a Sprint 6.
- **Ideias registradas:** dar mais destaque ao cartão da anomalia, que a pessoa de fora não citou; rever o limiar de ±10% da cor da anomalia; ADR de identidade visual da plataforma (fundo claro ou escuro).

## O que vou mudar na próxima sprint

- **Sprint de 6 dias, com um dia de folga planejado.**
- **Manter o plano por dia e a daily**, que funcionaram.
