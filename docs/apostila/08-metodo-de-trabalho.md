# 8. O método de trabalho

## Scrum para uma pessoa

O projeto segue um **Scrum adaptado** para quem trabalha sozinho com uma IA, com o GitHub como ferramenta central ([`docs/processo.md`](../processo.md)). O método foi transformado numa skill reutilizável, a **solo-scrumban**, que vale para outros projetos.

- **Product Owner (PO) e desenvolvedor:** Renan, que define as prioridades e toma todas as decisões de produto.
- **Scrum Master, tutor e revisor:** um assistente de IA, que conduz os rituais, explica os conceitos, revisa e, desde a Sprint 7, também executa: cria issues, branches, commits e PRs e faz o merge depois da aprovação do PO (o **modo gerente**).

### A sprint

Seis dias de trabalho, de segunda a sábado, com folga no domingo. Cada sprint é uma **milestone** do GitHub, com objetivo, compromisso, desafio e plano por dia.

| Ritual | Quando | O que produz |
|---|---|---|
| Planejamento | Início da sprint | Objetivo, issues com pontos, compromisso e desafio, plano por dia |
| Planning poker | No planejamento | Pontos para cada issue |
| Daily | Início de cada sessão | O que foi feito, o que será feito, os impedimentos |
| Fechamento do dia | Fim de cada sessão | A calibração de cada issue trabalhada e, desde a Sprint 9, o diário de campo |
| Revisão | Último dia | O **produto**: o que foi entregue, se o objetivo foi atingido, o que muda no plano |
| Retrospectiva | Último dia, depois da revisão | O **trabalho**: o que funcionou, o que travou, o que muda no método |

### Planning poker e velocidade

Cada issue recebe **pontos** na sequência de Fibonacci (1, 2, 3, 5, 8, 13). Os pontos são **relativos, e não horas**: uma issue de 8 é cerca do dobro de uma de 3. A sequência cresce em saltos porque, quanto maior a tarefa, maior a incerteza. PO e assistente votam separados e discutem as diferenças.

A **velocidade** é a soma dos pontos entregues numa sprint: 36, 34, 35, 42, 49 e 39 no compromisso das Sprints 3 a 8. Ela define o tamanho da sprint seguinte.

### Compromisso e desafio

O **compromisso** define o sucesso da sprint; o **desafio** (label `stretch`) só começa se sobrar capacidade. Todo trabalho acrescentado no meio da sprint vira uma issue com pontos, e uma issue que muda de tamanho é reestimada. Trabalho invisível distorce a velocidade.

### Calibração

Ao fim de cada sessão, cada issue trabalhada recebe um comentário: *"estimado 8 · percebido 5: as views já estavam prontas"*. Na Sprint 7, a calibração mostrou um padrão: as issues de dados e banco bateram com a estimativa, e as de análise saíram bem abaixo, porque o código foi escrito pelo assistente e o esforço do PO foi revisar e decidir. Desde a Sprint 8, o comentário traz também o tempo do PO. O percebido ficou perto do estimado (45 contra 47 pontos em 12 issues), mas o tempo do PO foi de 5 a 40 minutos por issue, sem acompanhar os pontos: no modo gerente, eles medem o trabalho da dupla, e não as horas do PO.

## O fluxo de uma issue

1. A issue nasce com **critérios de aceite** verificáveis, como caixas de seleção.
2. O trabalho acontece numa **branch** própria (`feat/...`, `docs/...`, `fix/...`).
3. Os commits seguem os **Conventional Commits** (`feat:`, `fix:`, `docs:`...).
4. O **PR** descreve a entrega e fecha a issue com `Closes #N`. O PR leva rótulo e responsável, mas não entra na milestone nem no quadro: só a issue conta, para o mesmo trabalho não aparecer duas vezes na velocidade.
5. Antes do merge: o "Files changed" do PR e a conferência dos critérios.
6. **Squash and merge** (todos os commits do PR viram um só na `main`) e o ritual local: `git switch main`, `git pull`, `git branch -D <branch>`. Com `git config --global fetch.prune true`, o próprio `pull` limpa as referências das branches já apagadas no GitHub.

## ADRs: decisões com memória

Uma **ADR** (*Architecture Decision Record*) registra uma decisão com contexto, decisão, **alternativas descartadas** e consequências. Quando a decisão muda, ganha uma **revisão datada**, sem apagar o texto original. Assim, qualquer pessoa pode rever uma escolha com os mesmos critérios de quem a fez. O projeto tem 10 ADRs, da fonte de dados à chuva em grade e à previsão.

Decisões de produto (objetivo, escopo, prioridade, aceite) são sempre do PO. O assistente apresenta opções, com prós, contras e uma recomendação, e espera.

## Evidência, e não afirmação

- **Prever antes de rodar:** antes de cada consulta, o PO prevê o resultado. A previsão transforma a saída num teste: quando não bate, há algo a aprender. Quase todas as pegadinhas do projeto foram achadas assim.
- **Verde não é sucesso:** a sonda do INMET "passou", mas só um controle positivo provou que o portal bloqueava scripts. Um teste sem controle pode passar pelo motivo errado.
- **A consulta decide:** quando a leitura de um gráfico e a do banco divergem, vale o banco.
- **Medir antes de mexer:** o `EXPLAIN ANALYZE` encontrou a causa real de uma lentidão que uma hipótese não resolveu.
- **A referência no seu melhor:** antes de declarar que algo novo venceu, conferir se a referência reproduz o resultado conhecido.
- **Receita testada do zero:** no fim de cada sprint, o banco é recriado e comparado com o principal. Desde a Sprint 8, o teste é feito num clone limpo do GitHub, com ambiente novo e com os comandos extraídos do próprio README, para testar o que está escrito.
- **Erro plantado:** colocar de propósito um dado errado e conferir se o alarme toca. Um teste que nunca falhou ainda não provou nada (capítulo 9).

## Segurança e boas práticas

O repositório é público, então nada sensível entra nele:

| O que | Onde fica |
|---|---|
| Senha do banco para o Python | `.env`, fora do Git (o repositório tem só o modelo `.env.example`) |
| Senha para o `psql` e o QGIS | `pgpass.conf` e `pg_service.conf`, no perfil do Windows |
| Dados brutos (INMET, IBGE, CPC) | `data/raw/`, fora do Git, com as fontes documentadas |
| Rascunhos de SQL | `sql/rascunho*.sql`, fora do Git |
| Documentos com dados pessoais e o brasão do Estado | Fora do repositório |

Antes de todo commit, `git status`; antes de todo merge, o "Files changed". As proteções do INMET (bloqueio de scripts, reCAPTCHA) são respeitadas: o download é manual.

> **Para fixar.** Por que o PR não entra na milestone da sprint, se ele é parte do trabalho?
>
> *Resposta:* porque a milestone mede a velocidade pelas issues. Se o PR também entrasse, o mesmo trabalho seria contado duas vezes no gráfico.
