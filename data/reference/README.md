# Dados de referência

Tabelas pequenas, montadas para o projeto a partir de fontes oficiais. Diferentemente de `data/raw/`, são versionadas.

## regionalizacao_es.csv

Relação dos 78 municípios do ES com a microrregião e a macrorregião de planejamento.

- **Fonte:** Lei Estadual nº 9.768, de 26/12/2011, com o Anexo Único na redação dada pela Lei nº 11.174/2020 (texto consolidado de LeisEstaduais.com.br, gerado em 19/01/2024; obtido em 18/11/2026). Macrorregiões conforme o Art. 6º.
- **Código dos municípios:** `cd_municipio` é o código IBGE, da Malha Municipal 2025.
- **Ajustes feitos ao cruzar a lei com o IBGE:**
  - "Baixo Gandu", grafado assim no Anexo Único, foi associado ao município de **Baixo Guandu** (IBGE 3200805);
  - "Atílio Vivacqua" foi grafado como **Atílio Vivácqua**, como no IBGE (3200706);
  - a lei chama a mesma microrregião de "Central Sul" (Arts. 4º e 6º) e de "Centro Sul" (Anexo Único); adotou-se **Central Sul**, o nome dos artigos.
- **Conferência:** 78 municípios, cada um em uma única microrregião; totais por microrregião iguais aos do mapa de microrregiões de planejamento do Idaf.

## pesos_merge_municipio.csv

Quanto cada célula da grade do MERGE pesa em cada município do ES ([ADR 0010](../../docs/decisoes/0010-chuva-em-grade-e-previsao.md)).

- **Fontes:** Malha Municipal 2025 do IBGE e a grade de 0,1° do MERGE. Gerado por `python -m etl.pesos_municipios`.
- **Colunas:** `cd_municipio`, `id_celula` (posição na grade completa do MERGE), `latitude` e `longitude` do centro da célula, `area_km2` (parte do município dentro da célula) e `peso` (essa área dividida pela do município; a soma por município é 1).
- **Conteúdo:** 78 municípios, 470 células e 995 pares. De 3 células (Piúma) a 50 (Linhares).
- **Conferência:** a área de cada município é igual à do IBGE, com diferença menor que 0,01 km². A exceção é Vitória, sem os 10,7 km² de Trindade e Martim Vaz.
- **Quando refazer:** se o IBGE publicar uma malha nova ou se a grade do MERGE mudar.

## Índices do El Niño e da La Niña (não versionados)

Os índices vêm de dois arquivos de texto do Climate Prediction Center (CPC/NOAA), lidos por `etl/load_indices.py` (ADR 0008):

- **RONI** (Relative Oceanic Niño Index), o índice oficial do CPC desde 01/02/2026: <https://www.cpc.ncep.noaa.gov/data/indices/RONI.ascii.txt>, salvo como `data/raw/enso/roni_2026-12-14.txt`;
- **ONI** (Oceanic Niño Index), o índice tradicional, usado como teste de sensibilidade: <https://www.cpc.ncep.noaa.gov/data/indices/oni.ascii.txt>, salvo como `data/raw/enso/oni_2026-12-14.txt`.
- **Obtidos em:** 14/12/2026. Os dois usam a versão 6 do ERSST e vão de DJF 1950 a SON 2026 (922 trimestres móveis).
- **Formato:** colunas `SEAS` (trimestre), `YR` (ano do mês central) e `ANOM` (anomalia, °C, duas casas); o ONI traz também `TOTAL` (temperatura).
- **Atualização:** o CPC publica um valor novo por mês, e os dos últimos dois meses ainda podem mudar. Para atualizar, baixe os arquivos com a data nova no nome e ajuste os caminhos em `etl/load_indices.py`; a carga substitui os valores que mudaram.
- **Tabelas na web, para conferência:** [RONI](https://www.cpc.ncep.noaa.gov/products/analysis_monitoring/enso/roni) e [ONI](https://www.cpc.ncep.noaa.gov/products/analysis_monitoring/enso/oni/v6/). Elas mostram uma casa decimal, arredondada do valor completo.

## CSVs anuais do INMET (não versionados)

As medições horárias de chuva e temperatura vêm dos CSVs do portal de dados históricos do INMET, lidos por `etl/load_measurements.py`. Os detalhes do canal (formato, atraso, bloqueio de scripts) estão no [levantamento dos canais do INMET](../../docs/levantamento-canais-inmet.md).

- **Fonte:** <https://portal.inmet.gov.br/dadoshistoricos>, um ZIP por ano, com um CSV por estação automática do Brasil. O download é manual: o portal recusa acesso por script, e o projeto não contorna essa proteção ([ADR 0002](../../docs/decisoes/0002-acesso-aos-dados.md)).
- **Onde salvar:** em `data/raw/inmet/`, só os CSVs das estações do ES (nomes que começam com `INMET_SE_ES_`). Com a série de 2006 a 30/11/2026, são 213 arquivos.
- **Obtidos em:** o ano de 2026, até 30/11/2026, em 17/12/2026; os anos de 2006 a 2025, na carga histórica da Etapa 2.
- **Horário:** os registros estão em UTC. O dia de Vitória (UTC−3) vai das 03:00 UTC de um dia às 02:59 UTC do dia seguinte, e as views fazem essa conversão. Por isso, **o último dia do ano corrente fica sempre incompleto, com 21 horas**, até a carga seguinte: as três horas que faltam estão no arquivo do mês seguinte. Na carga de novembro, o 31/10/2026 passou de 21 para 24 horas (completo em 7 das 11 estações), e o 30/11/2026 ficou com 21 horas em todas *(conferido em 17/12/2026)*.
- **Atualização do ano corrente** (feita em 17/12/2026, #109):
  1. baixe o ZIP do ano corrente e extraia os CSVs do ES;
  2. tire de `data/raw/inmet/` os arquivos antigos do ano (guarde-os, por exemplo, em `data/raw/inmet_ate_31-10-2026/`) e ponha os novos no lugar. Não deixe os dois na pasta: a carga lê os arquivos em ordem alfabética, e o antigo (`..._A_31-10-2026.CSV`) viria depois do novo (`..._A_30-11-2026.CSV`), sobrescrevendo com a versão anterior os valores que o INMET tenha revisto;
  3. rode `python -m etl.load_measurements`. A carga grava só as horas novas e as que o INMET revisou, registra cada arquivo na `manifesto_ingestao` e atualiza as duas views materializadas (mensal e diária). Com os 213 arquivos, levou 281 s em 17/12/2026, com a versão anterior do script, que regravava todas as linhas;
  4. rode o `dbt build`, dentro de `dbt/`. As tabelas de `marts`, que o painel e o boletim leem, só mudam aqui: sem este passo, o painel atualiza sem erro e **mostra os dados antigos**;
  5. atualize o painel no Power BI. Se ele não achar uma tabela nova de `marts` ("A chave não correspondia a nenhuma linha na tabela"), a lista de tabelas está guardada: no Power Query, use *Atualizar Visualização → Atualizar Tudo*;
  6. confira os números de referência antes e depois (consultas do `sql/validacao.sql`), atualize os que estão no README e acrescente a carga ao [CHANGELOG dos dados](../../docs/dados/CHANGELOG.md).

## MERGE nas estações e em novembro (não versionados)

O [notebook 06](../../notebooks/06-merge-contra-estacoes.ipynb) lê dois resultados de consultas no BigQuery, em `data/raw/merge/`:

| Arquivo | Consulta | Linhas (30/12/2026) |
|---|---|---|
| `merge_nas_estacoes.csv` | [`sql/bigquery/merge_nas_estacoes.sql`](../../sql/bigquery/merge_nas_estacoes.sql) | 103.516 |
| `merge_novembros.csv` | [`sql/bigquery/merge_novembros.sql`](../../sql/bigquery/merge_novembros.sql) | 27.550 |

As consultas leem o projeto privado `chuva-es-lab`. Quem não tem acesso a ele monta antes a tabela `merge_diario`, com `etl/coleta_merge.py`. Os números podem mudar um pouco se o INPE regravar dias antigos.

## Malha municipal do IBGE (não versionada)

As geometrias dos municípios vêm de `data/raw/ibge/ES_Municipios_2025.shp`, lido por `etl/load_municipalities.py`. Por ser dado bruto, o arquivo não fica no repositório. Para reproduzir a carga:

- **Fonte:** IBGE, Malhas Territoriais, **Malha Municipal 2025**, recorte por UF (ES), formato shapefile.
- **Página de download:** <https://www.ibge.gov.br/geociencias/organizacao-do-territorio/malhas-territoriais/15774-malhas.html>
- **Obtido em:** 18/11/2026.
- **Sistema de referência:** SIRGAS 2000 (EPSG:4674). A malha é compatível com a escala 1:250.000, o que admite erro de posição das divisas da ordem de 125 m.
- **Onde salvar:** extrair os arquivos (`.shp`, `.shx`, `.dbf`, `.prj`, `.cpg`) em `data/raw/ibge/`. São 78 feições.
- **Caso conhecido:** a estação A613 ("SANTA TERESA") fica a 21 m da divisa e cai em Santa Leopoldina pela consulta espacial. Como a distância é menor que a precisão da malha, mantém-se o resultado do `ST_Within`, sem correção manual. Ver o PR do #25.
