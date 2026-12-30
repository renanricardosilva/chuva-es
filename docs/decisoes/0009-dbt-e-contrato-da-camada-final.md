# 0009 — dbt na camada final e o contrato de consumo do banco

- **Data:** 2026-12-21
- **Status:** proposta (aceita no merge do PR)
- **Relação:** reorganiza as transformações das [ADRs 0004](0004-convencoes-de-agregacao.md), [0005](0005-media-estadual.md) e [0006](0006-anomalias-regionais.md) sem mudar as regras; base das issues #117 a #122 (Sprint 8); afeta o banco compartilhado com o ar-saude-es ([ADR 0005 de lá](https://github.com/renanricardosilva/ar-saude-es/blob/main/docs/decisoes/0005-banco-compartilhado-com-o-chuva-es.md))

## Contexto

O banco `ambiental_es` nasceu como MVP de um banco de dados ambientais do ES. Hoje ele serve ao painel do Power BI, aos mapas do QGIS, aos notebooks e, desde a Sprint 2 do ar-saude-es, a um segundo projeto (esquema `ar`). O próximo consumidor é um **boletim automatizado**, que vai ler o banco sem ninguém conferindo cada número antes da publicação.

As transformações estão em 16 views encadeadas nos arquivos `sql/04` a `sql/06`. Elas funcionam e foram conferidas, mas têm quatro limites para servir a um produto automatizado:

1. **Não há contrato.** Nada distingue uma view feita para ser consumida de uma etapa intermediária. Quando uma view muda, o consumidor descobre depois: foi o que aconteceu com o painel, que deixou de atualizar entre 12 e 17/12 sem que ninguém soubesse ([revisão de 17/12 da ADR 0007](0007-mapas-no-qgis.md#revisão-17122026-o-power-bi-e-a-view-materializada)).
2. **A qualidade é conferida à mão**, com rascunhos de SQL e previsões. Isso funciona numa sessão com o PO, mas não num boletim agendado.
3. **Não há catálogo.** A documentação está espalhada entre os `COMMENT ON`, o README, as ADRs e a apostila. Não há linhagem navegável, do arquivo do INMET até a tabela consumida.
4. **A ordem de execução é manual:** os scripts 04, 05 e 06 rodam em sequência, e o `CASCADE` de um apaga as views do outro.

## Decisão

### 1. O dbt cuida das transformações e dos testes da camada final

O projeto adota o **dbt Core** com o adaptador **dbt-postgres**, numa pasta `dbt/` deste repositório. Cada transformação vira um modelo (um `SELECT` versionado), as dependências entre modelos são declaradas com `ref()` e `source()`, e o dbt executa tudo na ordem certa, roda os testes e gera a documentação e a linhagem.

Continuam fora do dbt, por ora:

- **as cargas** (`etl/`), porque o dbt não extrai nem carrega dados, só transforma;
- **as tabelas de fatos e de dimensões** (`sql/01` a `sql/03`), que passam a ser as **fontes** do dbt;
- **as views espaciais do QGIS** (`sql/05`) e **as views da análise do El Niño** (`sql/06`), até a paridade da cadeia principal estar provada.

### 2. Três camadas, em esquemas separados

| Esquema | Prefixo | Materialização | Papel |
|---|---|---|---|
| `staging` | `stg_` | view | Uma por fonte: renomeia, converte tipos e não aplica regra de negócio |
| `intermediate` | `int_` | view | Etapas da regra (horas → mês no horário de Vitória, completude, razões) |
| `marts` | sem prefixo | **tabela** | **O contrato**: o que os consumidores podem ler |

A camada final é materializada como **tabela comum**, recriada a cada `dbt build`. Isso substitui as views materializadas (mesmo desempenho, sem o `REFRESH` na carga) e resolve, de quebra, a limitação do conector do Power BI, que não enxerga views materializadas. Os nomes seguem o padrão do projeto: português, minúsculas e sublinhado.

### 3. O contrato da camada final (versão 1)

| Tabela (`marts.`) | Grão | Conteúdo principal | Atualização |
|---|---|---|---|
| `estacoes` | uma linha por estação | código, nome, município, micro e macrorregião, situação no catálogo, coordenadas | a cada carga de estações |
| `chuva_mensal_estacao` | estação × mês | chuva (mm), horas com registro, completude, classe, mês suspeito | mensal, depois de cada carga do INMET |
| `climatologia_mensal_regiao` | nível × região × mês do calendário | média do período (mm), número de estações e de anos | mensal |
| `climograma_mensal_regiao` *(desde 26/12/2026)* | nível × região × mês do calendário | chuva e temperatura médias, mês seco, número de estações e de anos | mensal |
| `anomalia_mensal_estacao` | estação × mês | chuva, média da estação, razão | mensal |
| `anomalia_mensal_regiao` | nível × região × mês | chuva, média, razão, acumulado do ano e anomalia do acumulado | mensal |
| `grade_chuva_diaria_regiao` *(desde 30/12/2026)* | nível × região × dia | chuva em grade (mm), fração da área com pluviômetro | diária, quando a carga é rodada |
| `grade_climatologia_mensal_regiao` *(desde 30/12/2026)* | nível × região × mês do calendário | normal da grade, de 1998 a 2025 (mm), variação típica entre anos | diária, quando a carga é rodada |
| `grade_anomalia_mensal_regiao` *(desde 30/12/2026)* | nível × região × mês | chuva em grade, normal, diferença em mm e em razão, mês fechado | diária, quando a carga é rodada |

Regras do contrato:

- **Uma tabela do contrato só muda de forma por PR** que atualize esta lista e avise os consumidores (o painel, o boletim e o ar-saude-es). Coluna nova é compatível; coluna renomeada ou removida é quebra de contrato e exige versão nova do contrato.
- **Toda tabela do contrato tem testes** (chaves, relações, faixas plausíveis e regras de negócio, #119) e **descrição completa no catálogo** (dono, fonte, unidade e frequência, #120).
- **Os consumidores leem só `marts`.** O usuário somente leitura do boletim (#122) tem acesso apenas a esse esquema.
- A chuva diária, os índices de extremos e as fases do El Niño entram no contrato numa versão seguinte, depois da paridade da cadeia principal.

### 4. Convivência com as views atuais

As views `vw_*` continuam existindo e alimentando o painel, os mapas e os notebooks durante a migração. Uma view só é desligada quando:

1. o modelo correspondente tem **paridade de 100%** com ela (mesma contagem de linhas, mesma soma e diferença máxima igual a zero em todas as colunas numéricas), registrada no PR; e
2. **todos os consumidores dela** já foram apontados para o modelo novo.

O desligamento é decidido numa revisão desta ADR. Enquanto as duas existirem, a carga atualiza as views materializadas e, em seguida, roda o `dbt build`.

### 5. Ambiente e credenciais

- O dbt roda na mesma `.venv` do projeto, com as versões fixadas no `requirements.txt` (dbt-core 1.12 e dbt-postgres 1.11 suportam o Python 3.14, conferido em 21/12/2026). Se houver conflito de dependências com o pandas ou o Jupyter, ele passa para um ambiente próprio, e isso é registrado aqui.
- O perfil de conexão (`profiles.yml`) lê as credenciais das mesmas variáveis de ambiente do `.env`. Nenhuma senha entra no repositório.

## Alternativas consideradas

- **Continuar com SQL puro e testar com pytest:** não exige ferramenta nova, e o ar-saude-es já testa assim. Mas o catálogo, a linhagem e a ordem de execução teriam de ser construídos à mão, e o dbt é a ferramenta que o mercado pede para essa camada.
- **SQLMesh:** resolve o mesmo problema, com algumas vantagens técnicas (planos de mudança, ambientes virtuais), mas tem comunidade e demanda em vagas bem menores.
- **dbt direto no BigQuery:** pularia uma etapa, mas misturaria dois aprendizados grandes na mesma sprint. Com o dbt no PostgreSQL primeiro, a ida para a nuvem (Sprint 9) vira, em boa parte, uma troca de destino no perfil, com ajustes de dialeto.
- **Um repositório próprio para o banco ambiental, com um dbt para todos os domínios** (chuva, ar e os próximos): é o destino natural se o banco crescer para outros projetos. Fica como evolução, porque hoje o chuva-es é dono do esquema `public` e das dimensões compartilhadas.

## Consequências

- **O boletim pode começar** lendo as tabelas do contrato, mesmo antes de a migração terminar: os nomes e o grão estão fixados nesta ADR.
- **A receita do README ganha um passo** (`dbt build`), e o fechamento de cada sprint passa a conferi-lo.
- **O ar-saude-es não é afetado:** os esquemas novos são acrescentados, e as tabelas e views de que ele depende continuam iguais. O CI de lá, que cria o banco com o SQL deste repositório, continua funcionando.
- **O registro das cargas** (#121) segue o padrão do `ar.manifesto_ingestao` do ar-saude-es (nome, hash, linhas e período por arquivo), para os dois domínios terem a mesma forma de rastrear de onde veio cada dado.
- **O painel não depende mais de consulta nativa** e lê `marts` desde 26/12/2026 (#112 e #126).

## Evolução prevista

- **Nuvem (Sprint 9):** o mesmo projeto dbt rodando no BigQuery, com o catálogo também no Knowledge Catalog do Google Cloud, numa decisão única para este projeto e para o ar-saude-es (issue #37 de lá).
- **Novas fontes:** estimativas de chuva por sensoriamento remoto (CHIRPS, GPM IMERG) e outras redes de estações. Com elas, o boletim passa de mensal a **semanal**, porque o INMET publica a série com o mês fechado.
- **Contrato versão 2:** chuva diária, índices de extremos, fases do El Niño e o domínio da qualidade do ar.

## Revisão (25/12/2026): a nuvem de cada uso

A evolução acima previa este projeto e o ar-saude-es na mesma nuvem, o Google Cloud. A [ADR 0006 do ar-saude-es](https://github.com/renanricardosilva/ar-saude-es/blob/main/docs/decisoes/0006-nuvem-para-a-bronze.md), de 21/12/2026, decidiu outra divisão, que passa a valer aqui:

- **Azure:** o banco que os produtos leem (boletim, painéis), num PostgreSQL gerenciado, com o mesmo SQL, as mesmas cargas e o mesmo dbt.
- **Google Cloud:** laboratório deste projeto, com o mesmo projeto dbt no BigQuery e o catálogo no Knowledge Catalog. Nenhum produto lê de lá.

A escolha é reversível e será reavaliada até a retrospectiva da primeira semana de fevereiro de 2027, com os critérios daquela ADR, antes do fim do teste do Google Cloud. O que mantém a troca barata é a portabilidade: arquivos originais guardados, PostgreSQL padrão e dbt.

O checklist do que já está pronto para o primeiro produto está em [prontidao-boletim.md](../prontidao-boletim.md).

## Revisão (26/12/2026): o climograma entra no contrato

A tabela `climograma_mensal_regiao` (#127) é a sexta do contrato, com a chuva e a temperatura médias de cada mês. Tabela nova é compatível: a versão continua a 1, e nenhum consumidor precisa mudar. Ela ficou separada da `climatologia_mensal_regiao` para não alterar a tabela que o painel lê. As regras da temperatura estão na [revisão de 26/12/2026 da ADR 0004](0004-convencoes-de-agregacao.md#revisão-26122026-a-temperatura-e-o-climograma).

## Revisão (30/12/2026): a chuva em grade entra no contrato

As três tabelas `grade_*` (#150) trazem a chuva por município, com um nível a mais que as outras: `município`. Tabela nova é compatível, e a versão continua a 1. Elas têm outra origem: são calculadas e testadas no BigQuery e chegam prontas pelo `etl/load_grid.py`, e não pelo `dbt build` local. A carga confere de novo a chave, os territórios e os valores antes de trocar o conteúdo. O caminho está na [ADR 0010](0010-chuva-em-grade-e-previsao.md#revisão-30122026-os-modelos-da-grade-no-bigquery).
