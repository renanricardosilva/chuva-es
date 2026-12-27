# Revisão — Sprint 8: O banco pronto para servir

A revisão olha para o **produto**: o que foi entregue, se o objetivo foi atingido e o que isso muda no plano. Como o trabalho aconteceu está na [retrospectiva](../retrospectivas/sprint-08.md).

- **Período:** 21/12/2026 a 27/12/2026
- **Objetivo:** levar a camada final do banco para o dbt, com testes de qualidade, catálogo e linhagem publicados, e deixar o banco pronto para o projeto do boletim
- **Objetivo atingido?** Sim. Todo o compromisso (39 pontos) e 13 dos 18 pontos de desafio.

## O que foi entregue

- **Contrato da camada final** (#116, ADR 0009): as tabelas de `marts` são o que os produtos podem ler, com forma estável e versão.
- **Projeto dbt** (#117) e **cadeia da chuva** (#118): a regra saiu das views sem mudar nenhum número. Paridade de 100% nas 7 conferências, da chuva mensal (2.468 linhas) aos meses suspeitos (6).
- **Testes de qualidade** (#119): 54 na estreia e 82 no fim da sprint, com erro para o impossível e aviso para o improvável.
- **Catálogo de dados** (#120): [publicado](https://renanricardosilva.github.io/chuva-es/) a cada mudança por integração contínua, com dicionário e linhagem.
- **Registro das cargas** (#121): cada arquivo com o seu hash e o que trouxe de novo ou alterado, e o [CHANGELOG dos dados](../dados/CHANGELOG.md).
- **Prontidão para o boletim** (#122): quem lê, o que o banco já responde e o que falta; usuário de leitura que só enxerga o contrato; a nuvem de cada uso (revisão da ADR 0009).
- **Painel** (#112 e #126): sem as tabelas que nenhum visual usava e lendo o contrato, com os mesmos números.
- **Desafio:** Rx5day (#125), climograma, com a temperatura no contrato (#127), e a lista de valores extremos já conferidos (#133).
- **Fechamento** (#123): receita testada do zero, apostila na 2ª edição, com um capítulo novo, e portfólio atualizado em português e em inglês.
- **Não iniciado:** o relatório de qualidade em R (#124), que volta ao backlog.
- **Fora do planejado:** a #133 entrou na sprint com pontos; foram para o backlog a concepção do boletim (#135), a temperatura no painel (#141) e a investigação das temperaturas fora do padrão (#142).

### Receita do README

O teste foi feito em 27/12/2026, de um jeito mais rigoroso que o das sprints anteriores: num clone limpo do GitHub, com ambiente Python novo, um banco vazio e os mesmos arquivos do INMET, do IBGE e do CPC. Os comandos foram extraídos do próprio README, para testar o que está escrito.

- **Resultado:** todos os passos sem erro, 3.594.480 medições, `dbt build` com PASS=106 e WARN=0, e 0 diferenças na paridade.
- **Comparação com o banco principal:** a impressão digital do conteúdo (hash) de 20 tabelas e views. **18 são idênticas.** As outras duas, `marts.estacoes` e `vw_estacao_mapa`, têm 30 linhas no banco principal e 13 na receita, porque o principal também guarda as 17 estações do ar-saude-es, que dividem a mesma `dim_estacao`.
- **O que não foi testado:** o passo do usuário de leitura (`sql/07`), que pede uma senha digitada; ele foi conferido no banco principal em 25/12. O teste rodou em Linux com PostgreSQL 16, e o banco principal é Windows com PostgreSQL 18.

## Para quem isso avança

- **Quem lê o painel (histórias 1, 2 e 3):** os mesmos números, agora vindos de tabelas testadas.
- **Os leitores do futuro boletim** (secretário, subsecretário, imprensa e sociedade): o banco já responde quanto choveu, quanto era esperado e onde houve falha.
- **Quem quer conferir um número:** o catálogo mostra o caminho dele, do arquivo do INMET ao painel.

## Como ver

- [Catálogo de dados e linhagem](https://renanricardosilva.github.io/chuva-es/)
- [Climograma](../img/climograma.png) e [notebook 05](../../notebooks/05-climograma.ipynb)
- [Prontidão para o boletim](../prontidao-boletim.md)

## O que muda no plano

- **O banco está pronto para o boletim**, que será um projeto próprio e começa pela concepção (#135).
- **O boletim precisará de uma lista de eventos à parte:** o Rx5day mostrou que um índice feito para comparar anos deixa de fora as chuvas de dezembro de 2013.
- **Candidatos para a Sprint 9:** a nuvem de cada uso, a chuva diária e os extremos no contrato (versão 2), o relatório em R (#124), a temperatura no painel (#141), a investigação das temperaturas (#142) e a primavera de 2026 na análise do El Niño, com dezembro e o RONI de OND.
