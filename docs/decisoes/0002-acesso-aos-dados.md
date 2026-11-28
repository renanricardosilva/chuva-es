# 0002 — Acesso aos dados: portal para o histórico, API para os dados recentes

- **Data:** 2026-11-14
- **Status:** aceita; revista em 2026-11-28 (ver [Revisão](#revisão-28112026))
- **Relação:** complementa a [ADR 0001](0001-fonte-de-dados.md); baseada no [levantamento dos canais do INMET](../levantamento-canais-inmet.md) (#10)

## Contexto

A ADR 0001 definiu as estações automáticas do INMET como fonte de dados. Faltava decidir **como** obter esses dados. O levantamento de 13 e 14/11/2026 testou quatro canais:

- **Portal de dados históricos:** histórico completo desde 2000, em ZIPs anuais, mas com download apenas manual (o servidor recusa acesso por script) e atraso de semanas (em 13/11, dados até 31/10);
- **BDMEP:** dados com cerca de 1 h de atraso, mas com fluxo por e-mail, fila e um pedido por vez;
- **Tabela de Dados das Estações (TEMPO):** dados com menos de 1 h de atraso, mas protegida por reCAPTCHA e limitada a 6 meses por consulta;
- **API (apitempo):** único canal previsto para acesso automatizado; sem token, a rota de dados horários retorna HTTP 204, e a documentação oficial está indisponível.

As necessidades do produto são diferentes: as histórias 1 a 3 (comparação com a série histórica, períodos chuvoso e seco, informação para a imprensa) toleram atraso de semanas; a história 4 (últimas 24 h) exige dados horários com atraso de cerca de 1 h e coleta automatizada.

## Decisão

1. **Histórico (histórias 1 a 3):** obtido do portal de dados históricos, por download manual dos ZIPs anuais, com carga única da série e atualizações manuais periódicas.
2. **Dados recentes (história 4):** obtidos da API, com token, por coleta automatizada (robô diário, Etapa 4).
3. **Até a obtenção do token:** as histórias 1 a 3 seguem com o portal; dados recentes, quando necessários, são consultados manualmente na Tabela de Dados das Estações, sem automação.

## Alternativas consideradas

- **Portal para tudo:** descartado para os dados recentes, por causa do atraso de semanas, que não atende à história 4.
- **BDMEP:** dados atualizados, mas o fluxo por e-mail e fila inviabiliza a automação; mantido apenas para pedidos pontuais.
- **Automatizar a Tabela ou o portal contornando as proteções:** descartado. Os dois canais foram protegidos contra acesso automatizado (reCAPTCHA e bloqueio de scripts), e contornar essas proteções contraria o uso previsto pelo INMET.
- **Outras fontes (Cemaden, ANA, satélite):** fora do escopo atual, conforme a ADR 0001.

## Consequências

- A Etapa 4 (robô diário) fica **bloqueada até a obtenção do token**, pedido em 14/11/2026 (#12).
- O ETL precisa ler o formato do portal agora e o da API quando o token chegar; o uso provisório da Tabela introduz um terceiro formato.
- O painel deve informar a data da última atualização dos dados, como já preveem as histórias de usuário.
- Riscos registrados: documentação oficial da API indisponível; token sem prazo; dados brutos, sem validação pelo INMET; atualização manual sujeita a interrupções.
- Esta decisão deve ser revista quando o token for concedido, ou se for negado.

## Revisão (28/11/2026)

### O que mudou

Em 16/11/2026, o INMET respondeu por e-mail ao pedido do token (#12): por ora, o acesso às APIs é voltado a instituições públicas ou privadas interessadas em cooperação técnica com o Instituto, no âmbito de um **Acordo de Cooperação Técnica (ACT)**, a ser iniciado por ofício formal da SEAMA manifestando o interesse. A resposta indicou o portal e o BDMEP como os canais de acesso público aos dados.

### Decisão

O ACT **não será buscado nesta gestão** (decisão de 22/11/2026, no planejamento da Sprint 4). Um ACT é um instrumento institucional, que depende de tramitação formal entre os dois órgãos e de interesse recíproco, e não cabe no horizonte atual do projeto.

Efeitos sobre a decisão original:

1. **Histórico pelo portal (item 1):** mantido, sem mudança.
2. **Dados recentes pela API (item 2):** suspenso. Sem o token, não há canal autorizado para a coleta automatizada de dados com cerca de 1 h de atraso.
3. **Consulta manual à Tabela de Dados das Estações (item 3):** mantida apenas para consultas pontuais, sem automação.

### Consequências

- A **história de usuário 4** (últimas 24 horas) e a **Etapa 4** (robô diário) saem do horizonte próximo e voltam ao backlog, sem data.
- O produto se concentra nas histórias 1 a 3, que dependem só da série histórica do portal.
- Caminhos para retomar:
  - um ACT numa gestão futura;
  - verificar se algum órgão do Estado já tem cooperação com o INMET que possa abranger este uso;
  - outras fontes de dados recentes (por exemplo, Cemaden e ANA), o que exige um levantamento próprio e a revisão da [ADR 0001](0001-fonte-de-dados.md).
- O e-mail do INMET não é versionado no repositório, porque contém dados pessoais; ele fica arquivado na SEAMA.
