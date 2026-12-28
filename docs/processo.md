# Processo de trabalho

Como o projeto é conduzido: um Scrum adaptado para uma pessoa, com o GitHub como ferramenta central.

## Configuração do projeto

| Item | Valor |
|---|---|
| **Product Owner** | Renan Ricardo Silva |
| **Idioma** | português, na conversa e nos documentos; nomes de variáveis em inglês no Python |
| **Ambiente** | Windows, PowerShell, VS Code; Python na `.venv`, com versões fixadas |
| **Sprint** | seis dias, de segunda a sábado, com folga no domingo |
| **Modo de operação** | gerente: o assistente executa, o PO decide, e nada entra na `main` sem a aprovação dele |
| **Extras do fechamento** | a apostila (`docs/apostila/`) e o portfólio (repositório `renanricardosilva.github.io`) |

## Papéis

- **Product Owner e desenvolvedor:** Renan Ricardo Silva, que define as prioridades, toma as decisões de produto e executa o trabalho.
- **Scrum Master e revisão técnica:** apoio de um assistente de IA, que conduz os rituais, revisa código, textos e decisões, e propõe alternativas. Desde a Sprint 7, o assistente também executa (o *modo gerente* da skill solo-scrumban): cria issues, branches, commits e PRs e faz o merge, sempre depois da aprovação do PO. O banco e o Git local continuam com o PO.

## Sprints

- **Duração:** seis dias de trabalho, de segunda a sábado, com folga no domingo (desde a Sprint 6). A revisão e a retrospectiva são no sábado.
- **Daily:** cada sessão começa com o que foi feito, o que será feito e os impedimentos.
- **Planejamento:** cada sprint tem um **objetivo** (o que estará pronto e demonstrável no fim) e um **backlog** de issues, registrados numa milestone do GitHub.
- **Compromisso e desafio:** o backlog separa o **compromisso** (o que define o sucesso da sprint) das metas de **desafio**, marcadas com a label `stretch`, feitas apenas se sobrar tempo.
- **Diário de campo (desde a Sprint 9):** ao fim de cada sessão, um relato curto do dia, com o que aconteceu, o que surpreendeu e o que atrapalhou. É a memória da sprint para o fechamento.
- **Encerramento:** dois eventos separados, com um documento cada (desde a Sprint 8):
  - a **revisão** trata do **produto**: o que foi entregue, se o objetivo foi atingido, para quem isso avança e o que muda no plano (`docs/revisoes/`);
  - a **retrospectiva** trata do **trabalho**: promessas, velocidade, calibração, o que funcionou, o que travou, o que foi aprendido e o que muda no método (`docs/retrospectivas/`).

## Estimativa: planning poker

- Cada issue recebe **pontos** na sequência de Fibonacci (1, 2, 3, 5, 8, 13), registrados no campo **Estimate** do quadro.
- Os pontos são **relativos, não horas**: uma issue de 8 é cerca do dobro de uma de 3. A sequência cresce em saltos porque, quanto maior a tarefa, maior a incerteza.
- **Velocidade:** a soma dos pontos das issues entregues numa sprint. É conferida na retrospectiva e usada para calibrar o planejamento seguinte.
- **Calibração (desde a Sprint 7):** ao fim de cada sessão, cada issue trabalhada recebe um comentário com o estimado e o percebido, como *"estimado 5 · percebido 8: o layout levou o dobro"*. Desde a Sprint 8, o comentário traz também o tempo gasto pelo PO (*"· PO: 40 min"*), porque, no modo gerente, os pontos medem o esforço da dupla.

## Fluxo de uma issue

1. A issue nasce com **critérios de aceite verificáveis** e com as dependências registradas (*Blocked by*).
2. Ao começar, o cartão vai para **In Progress**, e o trabalho acontece numa branch própria.
3. Os commits seguem os [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, `chore:`, `test:`, `refactor:`...).
4. O PR descreve o que entrega e fecha a issue com `Closes #N`.
5. Antes do merge: revisão do PR e conferência dos critérios de aceite.
6. **Squash and merge**, exclusão da branch e atualização da `main` local.

## Definição de pronto

Uma issue só está pronta quando:

- todos os critérios de aceite foram verificados e marcados;
- o trabalho está integrado à `main` por um PR revisado;
- a documentação afetada foi atualizada;
- quando uma view usada pelo painel muda, o painel foi atualizado sem erro (desde a Sprint 7);
- quando um método novo é comparado com um de referência, a referência reproduz o resultado conhecido (desde a Sprint 7);
- as dependências novas entram no `requirements.txt` com a versão fixada (desde a Sprint 8).

## Fechamento da sprint

No último dia, além da revisão e da retrospectiva:

- a receita do README é testada do zero e conferida com o banco principal; desde a Sprint 8, num clone limpo do GitHub, com ambiente novo e sem credenciais;
- o README (roteiro e status) e a velocidade são atualizados, e a milestone é fechada;
- **a apostila do projeto** (`docs/apostila/`) é atualizada com o que a sprint entregou e decidiu (regra de 16/12/2026);
- **o portfólio** (repositório `renanricardosilva.github.io`) é atualizado com o projeto (regra de 16/12/2026).

## Decisões

Decisões de arquitetura e de método são registradas como ADRs em `docs/decisoes/`, com contexto, decisão, alternativas e consequências.

## Histórico de velocidade

| Sprint | Período         | Planejado         | Entregue                                         |
|--------|-----------------|-------------------|--------------------------------------------------|
| 1      | 08 a 10/11/2026 | –                 | – (antes do planning poker)                      |
| 2      | 11 a 14/11/2026 | –                 | ≈ 26 (estimado depois)                           |
| 3      | 15 a 21/11/2026 | 36 + 13 (desafio) | 36 (todo o compromisso; desafio não iniciado)    |
| 4      | 22 a 28/11/2026 | 34 + 8 (desafio)  | 34 + 1 de desafio (todo o compromisso)           |
| 5      | 29/11 a 05/12/2026 | 35 + 13 (desafio) | 35 + 8 de desafio (todo o compromisso; 6 sessões) |
| 6      | 07 a 12/12/2026 | 42 + 8 (desafio)  | 42 (todo o compromisso, em 5 sessões; desafio não iniciado) |
| 7      | 14 a 19/12/2026 | 49 + 21 (desafio) | 49 + 8 de desafio (todo o compromisso, em 6 sessões; 43 planejados, 46 e 49 com as mudanças de escopo) |
| 8      | 21 a 27/12/2026 | 39 + 18 (desafio) | 39 + 13 de desafio (todo o compromisso, em 7 sessões; 16 de desafio no planejamento, 18 com a #133) |
| 9      | 28/12/2026 a 02/01/2027 | 38 + 9 (desafio) | em andamento |
