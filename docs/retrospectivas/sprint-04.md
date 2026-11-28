# Retrospectiva — Sprint 4: Do banco ao painel

- **Período:** 22/11/2026 a 28/11/2026
- **Objetivo:** série histórica completa no banco (2006 a out/2026) e a primeira página do painel no Power BI, mostrando os meses mais chuvosos e mais secos de cada região do ES (história de usuário 2)
- **Resultado:** objetivo atingido, com todo o compromisso entregue e a média estadual como acréscimo

## Revisão: o que foi entregue

- **Convenções de agregação** (#41): ADR 0004, com o horário de Vitória, o calendário civil, a completude mensal por variável (válido ≥ 90%; baixa confiança de 75% a 90%; excluído < 75%) e a climatologia em duas etapas (estação → média simples das estações da região), com mínimo de 5 anos.
- **Série histórica** (#29): leitura dos dois formatos de arquivo do INMET e do `-9999` como ausência; 3.578.640 medições de 2006 a out/2026, exatamente o número calculado antes da carga, sem alterar os resultados da validação.
- **Views** (#30): `sql/04_views.sql`, com a chuva mensal por estação (horas do mês pelo calendário, considerando o horário de verão) e as climatologias por estação e por região.
- **Power BI** (#42): projeto `.pbip`, com o modelo em TMDL versionado no Git e o cache fora do repositório.
- **Página 1 do painel** (#43): segmentadores de escala e região, cartões, chuva média mensal, rankings dos 3 meses mais chuvosos e mais secos e participação das estações do ano, conferidos com as views.
- **Acabamento** (#44): tema escuro, cabeçalho no padrão da futura plataforma, cartões vazios quando não há região definida, botão ⓘ com os limites dos dados e print no README. Teste com uma pessoa de fora do projeto: entendeu o mês mais chuvoso e os gráficos de referência, e hesitou no intervalo de anos (o cartão foi renomeado e explicado).
- **Fechamento** (#45): receita do README testada de novo num banco descartável, já com a série completa e as views; README e retrospectiva atualizados.
- **Desafio** (#46): revisão da ADR 0002, registrando a resposta do INMET (a API exige um Acordo de Cooperação Técnica) e a decisão de não buscar o ACT nesta gestão; a história 4 e a Etapa 4 ficam suspensas.
- **Fora do planejado:** média estadual (ADR 0005: média simples das 4 macrorregiões, como nível explícito da view) e gráficos fixos de chuva anual por macro e microrregião, com a linha do estado. A chuva anual do estado (1.230,0 mm) confere exatamente com a média das 4 macrorregiões.

## As promessas da Sprint 3

1. **Deixar abertas só as abas em uso:** cumprida, sem novos incidentes de arquivo sobrescrito.
2. **Escrever a minha versão do SQL primeiro:** ajustada. Tentei no #30, mas misturar treino e entrega estava travando o projeto. Em 24/11, decidi treinar SQL numa conversa separada e, no projeto, ler e entender o código pronto.

## Velocidade

- **Planejado:** 34 pontos de compromisso + 8 de desafio (revisão da ADR 0002, notebook importando o `etl.inmet` e controle de qualidade dos valores).
- **Entregue:** 34 pontos, todo o compromisso, e 1 ponto de desafio: a revisão da ADR 0002 (#46). Os outros dois itens de desafio não foram iniciados e voltam ao backlog.
- A média estadual entrou no #44 por decisão de produto, sem reestimar os pontos. É a segunda sprint seguida com escopo ampliado sem reestimativa (na Sprint 3, foi a #26): a velocidade real está um pouco acima do número registrado.

## O que funcionou

- **Liberdade no painel:** nas etapas mais exatas (código, banco), o planejamento foi fundamental para dizer o que fazer. Na construção do painel, ter mais liberdade foi muito importante: dá espaço "artístico" para montar a página com o retorno visual do que já foi construído, entender como fica mais organizado, se precisa ou cabe mais informação e se vale trazer algo que ainda não tinha sido pensado (assim nasceram os gráficos fixos de comparação entre regiões).
- **Dividir a história grande:** separar a página funcional (#43) do acabamento (#44) garantiu o objetivo da sprint antes dos detalhes visuais.
- **Testar com quem está de fora:** cinco minutos com uma pessoa que não conhecia o projeto mostraram o único cartão que confundia.
- **Previsões antes de rodar:** a contagem da série histórica, a média do estado e os meses extremos foram previstos antes e conferidos depois.

## O que travou

- **SQL:** misturar o treino de SQL com a entrega estava atrasando o projeto e me confundindo. O processo foi ajustado (treino em separado).

## O que aprendi

- **SQL:** *views* com `CREATE OR REPLACE` (só aceita colunas novas no fim e não muda tipos), CTEs encadeadas, `UNION ALL` entre níveis de agregação, horas do mês pelo calendário com o fuso, e por que a soma das médias mensais é igual à média das somas anuais quando a composição é fixa.
- **Power BI:** projeto `.pbip` no Git; DAX com `HASONEVALUE`, `REMOVEFILTERS`, `RANKX`, `TOPN`, `ADDCOLUMNS`, `DIVIDE` e guardas para o estado vazio; interações entre segmentadores e visuais; linhas de referência por medida; tema em JSON.
- **Produto:** separar descrição de inferência (o empate de 0,1 mm entre junho e setembro é real como média, mas não como clima) e deixar os limites dos dados visíveis para quem lê.

## Impacto no plano

- **Sprint 5:** candidata natural é a história de usuário 1 (chuva do ano comparada com a média histórica), que exige a chuva mensal de cada região ano a ano e reabre a discussão sobre o preenchimento de falhas (ADR 0004, evoluções previstas).
- **Plataforma única de painéis:** o cabeçalho "[Tema] do ES · [pergunta]" foi pensado como padrão. Fica para decidir, num ADR de identidade visual, o fundo claro × escuro (o painel florestal é claro; o de chuva, escuro) e se todo painel terá uma página "Sobre os dados".
- **Backlog:** mapa das estações, climograma (chuva + temperatura), períodos pré-definidos na climatologia, nota sobre o PATH do `psql` no `docs/ambiente.md`, e dois itens de desafio desta sprint (notebook importando o `etl.inmet` e controle de qualidade dos valores).
- **História 4 e Etapa 4 suspensas** (revisão da ADR 0002): o produto se concentra nas histórias 1 a 3.

## O que vou mudar na próxima sprint

- **Plano por dia:** no planejamento, distribuir as issues pelos dias da sprint (por exemplo, terça a tarefa X, quarta a Y), para saber o que fazer em cada dia e encaixar o projeto na rotina.
- **Daily no início de cada sessão:** antes de começar, rever o que foi feito e o que não deu certo no dia anterior e ajustar o plano do dia.
