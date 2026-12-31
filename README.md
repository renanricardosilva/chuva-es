# chuva-es

*Pipeline automatizado de dados de chuva do INMET para o Espírito Santo — Python, PostgreSQL/PostGIS, QGIS e Power BI.*

![Painel de chuva do ES: chuva média mensal, meses mais chuvosos e mais secos e comparação entre regiões](docs/img/painel-pagina-1.png)

*Página 1 do painel no Power BI (história de usuário 2), aberta na média do estado.*

![Painel de chuva do ES: chuva de cada mês de 2026 e acumulado do ano comparados com a média do período, com a anomalia de +18% até novembro](docs/img/painel-pagina-2.png)

*Página 2 (histórias de usuário 1 e 3): cada ano comparado com a média do período, aberta em 2026 no estado.*

## Por que este projeto

As chuvas no Espírito Santo apresentam regionalidades ao longo do território, variando muito entre litoral, região serrana e norte do estado, mas a rede de estações automáticas do INMET tem apenas 11 estações em operação em solo capixaba. Transformar esses registros em informação por região apoia decisões sobre estiagem, eventos extremos e gestão ambiental — como as que envolvem a SEAMA e sua Gerência de Gestão e Qualidade Ambiental.

## Visão do produto

Um painel de chuva do Espírito Santo com dois públicos:

- **Gestão pública (SEAMA):** dados para embasar decisões, sobretudo sobre mudanças climáticas e episódios críticos de chuva.
- **Sociedade:** informação aberta sobre o histórico de chuvas, para pesquisadores, jornalistas, turistas e a população.

O painel compara o ano atual (ou um ano escolhido) com a série histórica, por localidade, e mostra a chuva hora a hora das últimas 24 horas.

### Histórias de usuário

**1. Comparação com a série histórica**
> **Como** gestor da SEAMA, **quero** comparar a chuva acumulada do ano atual com a média histórica da macrorregião que eu escolher, **para** identificar se a região está mais seca ou mais chuvosa que o normal e embasar decisões sobre estiagem ou eventos extremos.

- [x] Posso escolher uma macrorregião e um ano
- [x] Vejo a chuva acumulada mês a mês, ao lado da média do período de referência
- [x] Vejo, em destaque, quanto o acumulado está acima ou abaixo da média (%)
- [x] O painel informa até que data os dados vão

**2. Período chuvoso e seco**
> **Como** morador ou turista, **quero** ver em quais meses mais chove na região, **para** planejar atividades no período mais adequado (plantio, obras, viagens).

- [x] Vejo a chuva média de cada mês do ano, para a região escolhida
- [x] Os meses mais secos e mais chuvosos aparecem destacados

**3. Informação para a imprensa**
> **Como** jornalista, **quero** saber se a chuva deste ano está acima ou abaixo do normal na região, **para** informar a população com dados oficiais quando houver estiagem ou excesso de chuva.

- [x] Vejo o acumulado do ano comparado à média histórica, em percentual
- [x] Vejo a fonte e a data da última atualização dos dados

**4. Acompanhamento das últimas 24 horas** *(suspensa: depende de acesso à API do INMET; ver a [revisão da ADR 0002](docs/decisoes/0002-acesso-aos-dados.md#revisão-28112026))*
> **Como** gestor da SEAMA, **quero** ver a chuva hora a hora das últimas 24 horas nas estações do ES, **para** subsidiar a articulação da resposta do Estado, junto à Defesa Civil, em episódios de chuva intensa que possam evoluir para situações de emergência ou calamidade.

- [ ] Posso escolher uma estação e ver a chuva de cada hora das últimas 24 h, com o total acumulado
- [ ] O painel mostra o horário da última atualização
- [ ] O painel informa que os dados são de acompanhamento e não substituem os alertas oficiais da Defesa Civil e do Cemaden

### Limites declarados

- A rede de estações automáticas do INMET no ES é esparsa (11 estações em operação; 13 com as duas desativadas, que entram na série histórica), por isso chuvas muito localizadas podem não ser registradas.
- Com cerca de 20 anos de dados automáticos, o painel mostra **variabilidade**, mas não permite afirmar **tendências climáticas**, que exigem séries de 30 anos ou mais.

## O que o projeto entrega

- **Robô diário** que verifica diariamente se o INMET publicou dados novos e os processa
- **Banco de dados** PostgreSQL/PostGIS com estações, municípios e regiões
- **Mapas no QGIS** do estado e distribuição da chuva
- **Painel no Power BI** com análises regionalizadas
- **Análises em notebooks:** a chuva com o El Niño e a La Niña, a escolha do método de preenchimento de falhas e o climograma do estado e das regiões

## Banco de dados

Banco PostgreSQL/PostGIS (`ambiental_es`) num modelo dimensional (esquema estrela): uma tabela de fatos com as medições, cercada de tabelas de dimensões que dão contexto a elas.

| Tabela | O que guarda |
|---|---|
| `f_medicao` | medições horárias de cada estação e variável, com horário em UTC; dado ausente é gravado como NULL, nunca como zero |
| `dim_estacao` | 13 estações automáticas do INMET no ES (11 em operação e 2 históricas), com localização e município |
| `dim_variavel` | variáveis medidas: precipitação e temperatura do ar |
| `dim_municipio` | 78 municípios do ES, com os limites (IBGE) |
| `dim_microrregiao` e `dim_macrorregiao` | regionalização oficial do ES (Lei Estadual 9.768/2011) |
| `dim_fonte` | instituições que fornecem os dados |
| `f_indice_climatico` e `dim_indice` | índices do El Niño e da La Niña (RONI, o oficial, e ONI), do CPC/NOAA, por trimestre móvel ([ADR 0008](docs/decisoes/0008-analise-el-nino-la-nina.md)) |
| `manifesto_ingestao` | registro das cargas: uma linha por arquivo, com o hash e as linhas novas e alteradas ([CHANGELOG dos dados](docs/dados/CHANGELOG.md)) |

Conteúdo atual: medições de chuva e temperatura de **2006 a 30/11/2026** (3.594.480 linhas) e os índices RONI e ONI de **1950 a out/2026** (922 trimestres móveis cada).

As medições horárias são agregadas em *views* (`sql/04_views.sql`), conforme as regras das ADRs [0004](docs/decisoes/0004-convencoes-de-agregacao.md), [0005](docs/decisoes/0005-media-estadual.md) e [0006](docs/decisoes/0006-anomalias-regionais.md):

| View | O que mostra |
|---|---|
| `vw_chuva_mensal_estacao` | chuva de cada mês por estação, no horário de Vitória, com a completude e a classe do mês (válido, baixa confiança ou excluído). É uma view **materializada**: guarda o resultado pronto e é atualizada no fim de cada carga ([ADR 0007](docs/decisoes/0007-mapas-no-qgis.md#revisão-12122026-os-três-mapas-e-o-desempenho)) |
| `vw_climatologia_mensal_estacao` | chuva média de cada mês do ano por estação (mínimo de 5 anos válidos) |
| `vw_climatologia_mensal_regiao` | chuva média de cada mês do ano por estado, macro e microrregião, com o número de estações e de anos usados |
| `vw_anomalia_mensal_estacao` | anomalia de cada mês por estação: a chuva do mês dividida pela média daquele mês na estação |
| `vw_qc_anomalia_estacao` | controle de qualidade: compara a anomalia de cada estação com a mediana das outras estações do estado no mesmo mês e marca os suspeitos |
| `vw_anomalia_mensal_regiao` | anomalia e chuva de cada mês por estado e macrorregião, sem os suspeitos, com o acumulado do ano comparado com a média dos mesmos meses |

Para os mapas, as views de `sql/05_views_espaciais.sql` ([ADR 0007](docs/decisoes/0007-mapas-no-qgis.md)) acrescentam a geometria:

| View | O que mostra |
|---|---|
| `vw_microrregiao_mapa` e `vw_macrorregiao_mapa` | regiões dissolvidas a partir dos municípios (sem as ilhas oceânicas de Trindade e Martim Vaz), com a chuva média anual, o número de estações e de estações operantes e a área |
| `vw_estacao_mapa` | estações com a situação no catálogo do INMET, a chuva média anual e os anos de dados |
| `vw_anomalia_anual_macro_mapa` e `vw_anomalia_anual_estacao_mapa` | anomalia de cada ano por macrorregião e por estação, uma linha por ano |

Para a análise da chuva com o El Niño e a La Niña, as views de `sql/06_views_enso.sql` ([ADR 0008](docs/decisoes/0008-analise-el-nino-la-nina.md)):

| View | O que mostra |
|---|---|
| `vw_fase_enso` | fase de cada trimestre móvel pelo RONI e pelo ONI: El Niño ou La Niña quando o trimestre faz parte de um episódio oficial (5 trimestres seguidos além de ±0,5 °C), neutro nos demais |
| `vw_chuva_periodo_regiao` | chuva e anomalia do estado e das macrorregiões na primavera (out a dez), no verão (jan a mar) e no ano hidrológico (out a set), com a fase do El Niño e da La Niña de cada primavera e verão |
| `vw_chuva_diaria_estacao` | chuva de cada dia por estação, no dia civil de Vitória, com as horas do dia (23 ou 25 no horário de verão) e se o dia está completo; **view materializada**, atualizada pelo `load_measurements` |
| `vw_extremos_periodo_estacao` | índices de extremos do ETCCDI por estação e período: maior chuva em um dia (Rx1day), dias com 20 e 50 mm ou mais (R20mm, R50mm) e maior sequência de dias secos (CDD), com as regras de falha do ClimDex |
| `vw_extremos_periodo_regiao` | os mesmos índices por macrorregião (média das estações válidas) e para o estado (média das macrorregiões) |

- **Modelo e decisões:** [ADR 0003](docs/decisoes/0003-modelo-de-dados.md) e [diagrama do modelo](docs/modelo-dados.md); a camada final e o contrato de consumo do banco, com o dbt: [ADR 0009](docs/decisoes/0009-dbt-e-contrato-da-camada-final.md)
- **Validação:** o banco reproduz o notebook de exploração ([resultados](docs/validacao-a612.md))

### Como recriar do zero

Pré-requisitos:

- PostgreSQL com PostGIS, ambiente Python e arquivo `.env` configurados, conforme [docs/ambiente.md](docs/ambiente.md);
- dados brutos em `data/raw/` (não versionados): catálogo de estações do INMET, malha municipal do IBGE, CSVs anuais do INMET e os arquivos dos índices RONI e ONI do CPC/NOAA. As fontes estão em [data/reference/README.md](data/reference/README.md) e em [docs/levantamento-canais-inmet.md](docs/levantamento-canais-inmet.md).

Na raiz do projeto, com o ambiente virtual ativo (no Windows, use o caminho completo do `psql.exe` ou inclua a pasta dele no PATH, conforme o [docs/ambiente.md](docs/ambiente.md#banco-de-dados)):

```
psql -U postgres -d postgres -c "CREATE DATABASE ambiental_es;"
psql -U postgres -d ambiental_es -c "CREATE EXTENSION postgis;"
psql -U postgres -d ambiental_es -f sql/01_criar_tabelas.sql
python -m etl.load_stations
psql -U postgres -d ambiental_es -f sql/02_variaveis.sql
psql -U postgres -d ambiental_es -f sql/03_estacoes_fora_do_catalogo.sql
psql -U postgres -d ambiental_es -f sql/03b_trechos_suspeitos.sql
python -m etl.load_municipalities
python -m etl.load_measurements
python -m etl.load_indices
psql -U postgres -d ambiental_es -f sql/04_views.sql
psql -U postgres -d ambiental_es -f sql/05_views_espaciais.sql
psql -U postgres -d ambiental_es -f sql/06_views_enso.sql
```

**A ordem importa:** o `load_stations` cadastra a fonte INMET, de que o `03_estacoes_fora_do_catalogo.sql` precisa; o `load_municipalities` liga ao seu município todas as estações já cadastradas; e o `load_measurements` precisa das estações e das variáveis. O `load_indices` só precisa das tabelas. O `05_views_espaciais.sql` e o `06_views_enso.sql` vêm **sempre depois** do `04_views.sql`, que recria a view materializada da base e, com ela, apaga as views que dependem dela. Numa recarga dos dados, basta o `load_measurements`: ele mesmo atualiza a view materializada. O `03b_trechos_suspeitos.sql` vem **antes** do `04_views.sql`, que lê a lista dele. Todos os passos são idempotentes: podem ser executados de novo sem duplicar dados. A carga das medições leva de 4 a 5 minutos. Rode os comandos um de cada vez, conferindo a saída de cada um: um erro no começo (uma senha digitada errada, por exemplo) faz os passos seguintes falharem em cascata. A receita foi testada pela última vez em 27/12/2026, num clone limpo deste repositório, com ambiente novo e banco vazio, do primeiro comando ao `dbt build` da seção seguinte. O conteúdo de 18 das 20 tabelas e *views* comparadas saiu idêntico ao do banco principal; as outras duas listam estações e diferem porque o banco principal também guarda as do projeto ar-saude-es ([revisão da Sprint 8](docs/revisoes/sprint-08.md#receita-do-readme)).

### Camada final com o dbt

A camada final do banco é feita com o [dbt](https://docs.getdbt.com/), conforme a [ADR 0009](docs/decisoes/0009-dbt-e-contrato-da-camada-final.md). O projeto fica na pasta `dbt/`: as tabelas carregadas acima são as **fontes**, declaradas com descrição e aviso de dado velho, e os modelos ficam em três esquemas próprios do banco:

| Esquema | O que tem |
|---|---|
| `staging` | uma view por fonte, só com nomes e tipos arrumados |
| `intermediate` | as etapas das regras: chuva mensal (tabela, no lugar da view materializada), climatologia, anomalia e controle de qualidade por estação, chuva diária, Rx5day e temperatura mensal |
| `marts` | **o contrato**, as tabelas que o painel, o boletim e o ar-saude-es podem ler: `estacoes`, `chuva_mensal_estacao`, `climatologia_mensal_regiao`, `climograma_mensal_regiao`, `anomalia_mensal_estacao` e `anomalia_mensal_regiao` |

**[Catálogo de dados](https://renanricardosilva.github.io/chuva-es/)**: o dicionário de cada tabela e coluna, com fonte, unidade, frequência de atualização e responsável, e a linhagem de cada dado, da fonte ao modelo final. É gerado pelo dbt e publicado a cada merge que mexe no banco (`.github/workflows/catalogo.yml`), a partir de um banco vazio: descreve a estrutura, e não contém os dados. As mesmas descrições ficam gravadas no banco. Para vê-lo no seu computador, rode `dbt docs generate` e `dbt docs serve` dentro de `dbt/`.

As tabelas de chuva de `marts` reproduzem as views do `sql/04_views.sql`: a paridade (mesmas linhas, mesma soma, diferença máxima zero) é conferida pelo `sql/paridade_dbt.sql`. O painel do Power BI já lê `marts` (desde 26/12/2026); os mapas do QGIS e a análise do El Niño ainda leem as views, e por isso as duas camadas convivem.

Depois dos passos acima, com o ambiente virtual ativo:

```
cd dbt
dbt debug
dbt build
dbt source freshness
cd ..
psql -U postgres -d ambiental_es -P pager=off -f sql/paridade_dbt.sql
```

Para dar acesso a um produto que só lê o contrato, como o boletim, crie o usuário de leitura e defina a senha dele, que o psql pede sem gravar em lugar nenhum. O que o banco já entrega e o que falta está em [docs/prontidao-boletim.md](docs/prontidao-boletim.md):

```
psql -U postgres -d ambiental_es -f sql/07_usuario_leitura.sql
psql -U postgres -d ambiental_es -c "\password boletim"
```

O `dbt debug` confere a conexão; o `dbt build` cria os modelos e roda os testes de qualidade (chaves, grão, relações, faixas plausíveis e as regras de negócio das ADRs 0004 a 0006): quando falha um teste de erro das camadas `staging` ou `intermediate`, as tabelas de chuva de `marts` não são recriadas e ficam com a última versão boa. Já os testes sobre as próprias tabelas de `marts` rodam depois de elas serem recriadas: acusam o erro, mas não o barram. Por isso, **um produto automatizado só deve ler o contrato depois de um `dbt build` que terminou sem erro** (código de saída 0). Os avisos apontam valores improváveis para conferir e não interrompem nada. Depois de investigar um valor, registre-o em `dbt/seeds/valores_conferidos.csv`, com a conclusão e o motivo: o aviso não se repete, a menos que uma carga mude o valor. O `dbt build` precisa ser rodado de novo depois de cada carga das medições, porque as tabelas de `marts` não se atualizam sozinhas; o `dbt source freshness` avisa se a última medição carregada está velha demais (aviso com 45 dias, erro com 75). A conexão está em `dbt/profiles.yml`, sem senha: os valores vêm das variáveis de ambiente `PGHOST`, `PGPORT`, `PGUSER` e `PGDATABASE`, com o banco local como padrão, e a senha vem da `PGPASSWORD` ou, se ela não existir, do `pgpass.conf` do PostgreSQL. Para usar o banco de teste, defina antes `$env:PGDATABASE = "ambiental_es_teste"`. Os comandos precisam ser rodados dentro da pasta `dbt/`, onde está o `profiles.yml`.

## Chuva em grade e previsão: as coletas diárias

Em construção (Sprint 9). Todo dia, um [workflow do GitHub Actions](.github/workflows/coleta-merge.yml) busca no servidor do INPE a chuva em grade de 10 km, recorta o ES e guarda a série no Google Cloud, sem chave de acesso. Ele também detecta os dias que o INPE regravou. As fontes, as licenças e os limites estão na [ADR 0010](docs/decisoes/0010-chuva-em-grade-e-previsao.md).

Depois de cada coleta, um segundo [workflow](.github/workflows/modelos-nuvem.yml) roda o dbt no BigQuery e transforma as células em três tabelas por município, microrregião, macrorregião e estado, com testes: a chuva de cada dia, o normal de cada mês (média de 1998 a 2025) e a diferença. É o mesmo projeto da pasta `dbt/`: os modelos da grade ficam em `dbt/models/grade/` e só ligam no destino `bigquery`, então o `dbt build` do seu computador não muda. Para testá-los no PostgreSQL, com dados de exemplo, num banco descartável:

```
psql -U postgres -d ambiental_es_teste -f dbt/exemplo/merge_diario.sql
cd dbt
$env:PGDATABASE = "ambiental_es_teste"
dbt build --vars "{grade: true}" --select "+path:models/grade" "path:tests/grade"
```

Quando os testes passam, as três tabelas são publicadas como **[dados abertos](https://github.com/renanricardosilva/chuva-es/releases/tag/dados-grade)** (CC BY-SA 4.0), com o [erro medido e o modo de usar](docs/dados-abertos-grade.md). Para levá-las ao contrato do seu PostgreSQL, sem senha da nuvem:

```
python -m etl.load_grid
```

Com a grade no banco, dá para procurar pluviômetros que podem ter parado: estações que marcaram zero por muitos dias enquanto chovia em volta ([ADR 0006](docs/decisoes/0006-anomalias-regionais.md#revisão-31122026-zeros-suspeitos)). Rode depois de cada carga das medições:

```
python -m etl.zeros_suspeitos
```

Outro [workflow](.github/workflows/coleta-ecmwf.yml) guarda, todo dia, a previsão de chuva do ECMWF para os 14 dias seguintes, com as probabilidades calculadas pelo próprio centro. O projeto não faz previsão própria.

Para testar no computador, sem a nuvem: os três primeiros dias do mês atual do MERGE e uma rodada de previsão.

```
pip install -r requirements-nuvem.txt
python -m etl.coleta_merge --destino saida --meses 1 --maximo 3
python -m etl.coleta_ecmwf --destino saida --desde 2026-12-28 --ate 2026-12-28
```

Os testes rodam com `python -m pytest tests`.

## Mapas no QGIS

Três mapas da chuva no ES, num projeto QGIS (`qgis/chuva-es.qgs`) ligado ao banco pelas views espaciais. As escolhas de cor, de classe e de desempenho estão na [ADR 0007](docs/decisoes/0007-mapas-no-qgis.md).

| Onde o ES é monitorado | Onde chove mais | Como foi 2015 |
|---|---|---|
| ![Mapa da rede de estações automáticas do INMET no ES](docs/img/mapa-rede-estacoes.png) | ![Mapa da chuva média anual por microrregião e por estação](docs/img/mapa-chuva-media.png) | ![Mapa da anomalia da chuva de 2015 por macrorregião e por estação](docs/img/mapa-anomalia-2015.png) |
| A Noroeste, a microrregião mais seca, tem duas estações na série e nenhuma operante; o Norte tem 1 estação operante para 14 mil km² | Chove até 60% mais na serra central do que no noroeste, e estações a 32 km uma da outra diferem em 375 mm por ano | Em 2015, choveu 40% menos que a média no estado; a Central (−48%) e a Metropolitana (−44%) foram as mais secas |

- **Abrir o projeto:** a conexão é feita pelo serviço `chuva_es`, sem senha no projeto ([docs/ambiente.md](docs/ambiente.md#qgis)). Cada layout segue um tema do mapa.
- **Outros anos da anomalia:** troque a variável do projeto `ano_mapa` (*Projeto → Propriedades → Variáveis*) e atualize o layout; a simbologia, os rótulos e o título acompanham.

## A chuva e o El Niño e a La Niña

![Anomalia do total de chuva no Espírito Santo em cada primavera e cada verão de 2007 a 2026, com as barras coloridas pela fase do RONI: as primaveras de El Niño de 2014, 2015 e 2023 estão entre as mais secas](docs/img/enso-primavera-verao.png)

*Chuva de cada primavera (out a dez) e verão (jan a mar) no estado, comparada com a média do período e colorida pela fase do RONI, o índice oficial do CPC/NOAA desde 2026.*

As secas e as chuvas intensas no ES acompanham o El Niño e a La Niña? A análise de 2006 a 2026 ([notebook 03](notebooks/03-secas-chuvas-intensas-enso.ipynb), método na [ADR 0008](docs/decisoes/0008-analise-el-nino-la-nina.md)) compara o total de chuva e quatro índices de extremos do padrão ETCCDI/ClimDex (maior chuva em um dia, dias com 20 e com 50 mm ou mais e maior sequência seca), no estado e nas quatro macrorregiões.

- **O sinal aponta para seca com El Niño.** As primaveras e os verões com El Niño tenderam a ter menos chuva, menos dias de chuva forte e veranicos mais longos: 45 das 50 correlações (5 variáveis, 5 regiões e 2 estações do ano) têm esse sinal. No estado, a mediana das primaveras de El Niño ficou 44 pontos percentuais abaixo da das primaveras de La Niña.
- **Mas o sinal é estatisticamente frágil.** Nenhum teste passa na correção para múltiplos testes (Benjamini-Hochberg): com 5 primaveras e 5 verões de El Niño, 20 anos não bastam para afirmar. Parte do sinal vem da seca de 2015/16; sem ela, a diferença da primavera no estado cai pela metade.
- **Os resultados mais robustos**, que se mantêm com o ONI e sem 2015/16: veranicos mais longos na primavera do Norte e menos dias de chuva acima de 50 mm no verão da Central.
- **Os ciclos:** o ano hidrológico (out a set) mais seco foi 2015/16 (−47%), no meio de três anos secos seguidos, de 2014/15 a 2016/17 (a crise hídrica); de 2008/09 a 2011/12, foram quatro anos chuvosos seguidos.
- **Para a gestão:** é um sinal de atenção, e não uma previsão. A análise mostra o que aconteceu nos episódios de 2006 a 2026, e não o que vai acontecer no verão de 2026/27.

## A chuva e a temperatura ao longo do ano

![Climograma do Espírito Santo e das quatro macrorregiões: a chuva se concentra de outubro a março, a temperatura média varia de 20,6 a 26,0 °C e os meses secos vão de junho a setembro](docs/img/climograma.png)

*Chuva e temperatura médias de cada mês, com a escala fixa de 2 mm para 1 °C dos diagramas de Walter e Lieth. Um mês é seco quando a chuva, em mm, não passa do dobro da temperatura, em °C.*

- **A chuva muda muito mais que a temperatura:** dezembro tem cinco vezes a chuva de junho, e a temperatura média varia 5,4 °C ao longo do ano.
- **Meses secos:** 4 na Central, 3 no Norte, 1 no Sul e nenhum na Metropolitana. Alguns estão em cima do limite, como julho no estado, seco por 0,3 mm.
- **Cuidado com a Metropolitana:** a média junta o litoral (26,4 °C em janeiro) e a serra (20,5 °C) e não descreve nenhum dos dois.

O método está na [revisão da ADR 0004](docs/decisoes/0004-convencoes-de-agregacao.md#revisão-26122026-a-temperatura-e-o-climograma), e a análise, no [notebook 05](notebooks/05-climograma.ipynb).

## A primavera de 2026: menos chuva, em mais dias

![Dois mapas do ES por município, da primavera de 2026 contra a média de 1998 a 2025. À esquerda, a chuva: Norte 26% e Central 27% abaixo do normal, Metropolitana no normal e Sul 10% acima. À direita, os dias com chuva: as quatro regiões acima do normal, de 1,9 a 5 dias](docs/img/mapa-primavera-2026.png)

- **No estado, choveu 12% menos que o normal, em 3 dias de chuva a mais.** Em 35 dos 78 municípios, foi assim: menos água, em mais dias.
- **A virada foi em dezembro.** Até 30 de novembro, a chuva estava 6% acima do normal; de 1 a 21 de dezembro, choveu só metade do esperado.
- **Hachurado quer dizer "a conferir":** quatro municípios destoam dos vizinhos e do próprio histórico, e um pluviômetro com defeito pode ser a causa.

É uma estimativa por satélite e pluviômetros, e não uma medição em cada município. Método, conferência com as estações e limites: [notebook 07](notebooks/07-mapa-primavera-2026.ipynb).

## Quanto confiar na chuva em grade

![À esquerda, a chuva do mês na grade contra a da estação, com a grade 20% abaixo em média; à direita, a correlação diária cai de 0,92 com pluviômetro na célula para 0,76 sem nenhum por perto](docs/img/merge-contra-estacoes.png)

*Cada ponto é um mês em uma das 13 estações do INMET, de 2006 a 2026, comparado com a célula de 10 km do MERGE (CPTEC/INPE) em que ela está.*

- **A grade acompanha as estações, mas marca menos chuva:** 20% a menos em média, de 12% a 27% conforme a estação.
- **Ela diz bem se o mês foi mais ou menos chuvoso que o normal:** concorda com a estação em 88% dos meses.
- **Ela ameniza os temporais:** dos dias com 50 mm ou mais na estação, passa de 50 mm em menos da metade.
- **Sem pluviômetro por perto, confie menos:** a correlação diária cai de 0,92 para 0,76.

Por isso, a grade serve para comparar municípios e regiões com o normal, e a estação, para o total num ponto e para os recordes. A comparação não é independente, porque o INMET alimenta o MERGE. O método e os limites estão no [notebook 06](notebooks/06-merge-contra-estacoes.ipynb), e as decisões, na [ADR 0010](docs/decisoes/0010-chuva-em-grade-e-previsao.md#revisão-30122026-quanto-confiar-na-grade).

## A previsão contra o que choveu

![Dois gráficos do erro da previsão por dias de antecedência, em relação à média do período. Como publicada, a do AIFS fica abaixo da média até 7 dias, e a do IFS, só no dia seguinte. Descontado o exagero médio, o AIFS fica abaixo até 9 dias, e o IFS, até 8](docs/img/previsao-erro-por-prazo.png)

*Macrorregiões do ES, de 22/09 a 30/12/2026. Previsão: ECMWF (IFS e AIFS, rodada das 0h UTC), CC BY 4.0, recortada e agregada para o ES por este projeto. Observado: MERGE, CPTEC/INPE.*

**São só 100 dias, e eles não permitem concluir qual modelo é melhor no ES.** O que está pronto é o método, para repetir com mais dias. Neste período:

- **A previsão anunciou chuva demais:** cerca de 31% a mais que a grade, na véspera. Parte disso pode ser da própria grade, que marca 20% a menos que as estações.
- **O AIFS, de inteligência artificial, errou menos na quantidade** do que o IFS, o modelo físico. Em dizer se chove ou não no dia seguinte, os dois empataram.
- **Só na véspera o ganho do AIFS sobre a média foi seguro.** Descontado o exagero, foi seguro até 6 dias.

O projeto descreve o que os dados mostram e não emite previsão nem alerta. Previsto e observado lado a lado, método e limites: [notebook 08](notebooks/08-previsao-contra-observado.ipynb).

## Fonte dos dados

- [INMET — dados históricos das estações automáticas](https://portal.inmet.gov.br/dadoshistoricos)
- [CPC/NOAA — índices RONI e ONI](https://www.cpc.ncep.noaa.gov/data/indices/) (El Niño e La Niña)
- [MERGE — CPTEC/INPE](https://ftp.cptec.inpe.br/modelos/tempo/MERGE/GPM/) (chuva diária em grade, em construção)
- [ECMWF — dados abertos](https://www.ecmwf.int/en/forecasts/datasets/open-data) (previsão de chuva, em construção)
- [IBGE — Malha Municipal 2025](https://www.ibge.gov.br/geociencias/organizacao-do-territorio/malhas-territoriais/15774-malhas.html) (limites dos municípios)
- Lei Estadual nº 9.768/2011, com a redação da Lei nº 11.174/2020 (microrregiões e macrorregiões de planejamento do ES)

## Roteiro

- [x] Etapa 0 — Fundação: repositório, documentação e sonda do INMET
- [x] Etapa 1 — Entendimento dos dados (estação Vitória - A612)
- [x] Etapa 2 — Extração e transformação (ETL) *— série de 2006 a nov/2026, nos dois formatos de arquivo do INMET*
- [x] Etapa 3 — Modelagem e banco de dados
- [ ] Etapa 4 — Robô diário de verificação e atualização *— suspensa: a API do INMET exige um Acordo de Cooperação Técnica, que não será buscado nesta gestão ([ADR 0002](docs/decisoes/0002-acesso-aos-dados.md#revisão-28112026))*
- [x] Etapa 5 — Mapas no QGIS *— rede de estações, chuva média anual e anomalia de um ano ([ADR 0007](docs/decisoes/0007-mapas-no-qgis.md))*
- [ ] Etapa 6 — Do QGIS ao código (PostGIS)
- [x] Camada final do banco *— modelos em dbt, testes de qualidade, contrato de consumo, catálogo publicado e registro das cargas ([ADR 0009](docs/decisoes/0009-dbt-e-contrato-da-camada-final.md)), na Sprint 8*
- [ ] Etapa 7 — Painel no Power BI *— páginas 1 e 2 prontas (histórias de usuário 1, 2 e 3); a história 4 está suspensa (ADR 0002)*
- [ ] Etapa 8 — Validação e aplicação
- [ ] Etapa 9 — A chuva de cada município *— grade diária do INPE na nuvem e a previsão de centros oficiais ([concepção](docs/concepcao.md) e [ADR 0010](docs/decisoes/0010-chuva-em-grade-e-previsao.md)), a partir da Sprint 9*
- [x] Análises complementares *— a chuva e o El Niño e a La Niña ([ADR 0008](docs/decisoes/0008-analise-el-nino-la-nina.md)) e o machine learning no preenchimento de falhas ([ADR 0004](docs/decisoes/0004-convencoes-de-agregacao.md#revisão-18122026-machine-learning-no-preenchimento)), na Sprint 7; o climograma, na Sprint 8*

## Status

🚧 Em construção — os dados do INMET de 2006 a nov/2026 estão num banco PostgreSQL/PostGIS, ligados aos municípios e às regiões do ES, e o **painel no Power BI** tem duas páginas: em que meses chove mais e menos, no estado e em cada região (história de usuário 2), e como cada ano se compara com a média do período, mês a mês e no acumulado (histórias 1 e 3). Três **mapas no QGIS** mostram a rede de estações, a chuva média e a anomalia de um ano. A **camada final do banco** é feita com o dbt, com testes de qualidade e um [catálogo publicado](https://renanricardosilva.github.io/chuva-es/). As **análises em notebooks** mostram a relação da chuva com o El Niño e a La Niña, testam o machine learning no preenchimento de falhas e desenham o climograma do estado e das regiões, e uma **apostila** explica os conceitos e as decisões do projeto ([docs/apostila/](docs/apostila/)).

- **Destaques:**
  - [painel no Power BI](powerbi/) (prints no topo): chuva média de cada mês, meses mais chuvosos e mais secos e comparação entre as regiões, na página 1; chuva de cada ano contra a média, com a anomalia em destaque, na página 2;
  - [camada final com o dbt](#camada-final-com-o-dbt): modelos e testes para as estações (no PostgreSQL) e para a grade (no BigQuery), um contrato de 9 tabelas para os produtos que leem o banco e o [catálogo com a linhagem](https://renanricardosilva.github.io/chuva-es/);
  - [a primavera de 2026](#a-primavera-de-2026-menos-chuva-em-mais-dias): dois mapas por município, do total e dos dias com chuva ([notebook 07](notebooks/07-mapa-primavera-2026.ipynb));
  - [a previsão contra o que choveu](#a-previsão-contra-o-que-choveu): o IFS e o AIFS, do ECMWF, contra o MERGE, por macrorregião e antecedência, em 100 dias ([notebook 08](notebooks/08-previsao-contra-observado.ipynb));
  - [quanto confiar na chuva em grade](#quanto-confiar-na-chuva-em-grade): o MERGE, do CPTEC/INPE, contra as 13 estações do INMET, em 20 anos ([notebook 06](notebooks/06-merge-contra-estacoes.ipynb));
  - [climograma](#a-chuva-e-a-temperatura-ao-longo-do-ano): chuva e temperatura de cada mês e os meses secos, no estado e nas macrorregiões ([notebook 05](notebooks/05-climograma.ipynb));
  - [a chuva e o El Niño e a La Niña](#a-chuva-e-o-el-niño-e-a-la-niña): sinal coerente de primaveras e verões mais secos com El Niño, mas estatisticamente frágil em 20 anos ([notebook 03](notebooks/03-secas-chuvas-intensas-enso.ipynb), [ADR 0008](docs/decisoes/0008-analise-el-nino-la-nina.md));
  - [mapas no QGIS](#mapas-no-qgis): a rede de estações, a chuva média anual e a anomalia de 2015, com o mapa da anomalia parametrizado pelo ano;
  - [validação cruzada dos métodos de preenchimento de falhas](notebooks/02-validacao-cruzada-preenchimento.ipynb): 2.171 testes; a ponderação regional (as 3 estações mais próximas) foi o método recomendado ([revisão da ADR 0004](docs/decisoes/0004-convencoes-de-agregacao.md#revisão-10122026-validação-cruzada-dos-métodos-de-preenchimento));
  - [método das anomalias](docs/decisoes/0006-anomalias-regionais.md) para a série regional ano a ano, com controle de qualidade por consistência espacial;
  - [Banco de dados](#banco-de-dados): 13 estações, 78 municípios e cerca de 3,6 milhões de medições horárias de chuva e temperatura, com as regras em *views* e em modelos do dbt;
  - [decisões registradas](docs/decisoes/) em ADRs, da escolha da fonte de dados às convenções de agregação e à média estadual;
  - [machine learning no preenchimento de falhas](notebooks/04-machine-learning-preenchimento.ipynb): gradient boosting contra a ponderação regional, deixando um ano inteiro de fora a cada rodada; empate (56,5 contra 56,1 mm de RMSE, intervalo de 95% incluindo o zero), e a ponderação regional continua sendo o método ([revisão da ADR 0004](docs/decisoes/0004-convencoes-de-agregacao.md#revisão-18122026-machine-learning-no-preenchimento));
  - [validação do banco](docs/validacao-a612.md): o banco reproduz o notebook de exploração;
  - [exploração dos dados de Vitória, 2021–2025](notebooks/01-exploracao-vitoria.ipynb): leitura dos arquivos do INMET, análise de completude, investigação das falhas da estação e primeiras análises da chuva.
- **Próximos passos:** definidos no planejamento da Sprint 9. O maior é o **boletim automatizado** da SEAMA, que será um projeto próprio e começa pela concepção (#135); o que o banco já entrega para ele está em [docs/prontidao-boletim.md](docs/prontidao-boletim.md). Candidatos no backlog: a chuva diária e os extremos no contrato, o relatório de qualidade em R (#124), a temperatura no painel (#141), a investigação das temperaturas fora do padrão (#142) e a primavera de 2026 na análise do El Niño, com dezembro e o RONI de OND.
