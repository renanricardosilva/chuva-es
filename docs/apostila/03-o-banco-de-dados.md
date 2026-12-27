# 3. O banco de dados

## O modelo: um esquema estrela

O banco `ambiental_es` (PostgreSQL com PostGIS) usa um **modelo dimensional**, também chamado de **esquema estrela** ([ADR 0003](../decisoes/0003-modelo-de-dados.md)): uma **tabela de fatos** com as medições, cercada de **dimensões** que dão contexto a elas.

- **Fato:** `f_medicao`, uma linha por estação, variável e hora (3,6 milhões de linhas). Guarda o valor medido e mais nada.
- **Dimensões:** `dim_estacao` (13), `dim_variavel` (chuva e temperatura), `dim_municipio` (78, com o limite geográfico), `dim_microrregiao` (10), `dim_macrorregiao` (4) e `dim_fonte` (INMET, CPC/NOAA).
- **Índices climáticos:** `dim_indice` e `f_indice_climatico`, com o RONI e o ONI por trimestre (capítulo 6).

O diagrama completo está em [`docs/modelo-dados.md`](../modelo-dados.md).

## As escolhas e os porquês

| Escolha | Por quê |
|---|---|
| **Formato longo** (uma linha por variável, e não uma coluna por variável) | Uma variável nova (umidade, PM10) entra como uma linha na `dim_variavel`, sem mudar a tabela de fatos. É o que permite que o banco cresça para outras fontes. |
| **Ausência como `NULL`** | As horas sem registro são gravadas, e não omitidas. Assim a completude sai direto em SQL, e a falta de dado não se confunde com seca. |
| **Tempo em UTC** (`timestamptz`) | É contínuo, sem as horas repetidas ou inexistentes do horário de verão. A conversão para o horário de Vitória fica nas views. |
| **Chave composta** (estação + variável + hora) | Impede duplicatas e permite cargas **idempotentes**. |
| **SIRGAS 2000** (EPSG:4674) | O referencial oficial do Brasil, o mesmo da malha do IBGE. Para medir distâncias e áreas em metros, os mapas usam a projeção UTM 24S (EPSG:31984). |

## Idempotência

Uma operação é **idempotente** quando rodá-la de novo dá o mesmo resultado, sem duplicar nada. No projeto, toda carga e todo script é idempotente:

- `CREATE TABLE IF NOT EXISTS` e `CREATE OR REPLACE VIEW`;
- `INSERT ... ON CONFLICT DO UPDATE`: se a linha já existe (pela chave), ela é atualizada em vez de duplicada.

É isso que permite atualizar o ano corrente só trocando os arquivos e rodando a carga de novo, e é isso que a **receita do README** testa no fim de cada sprint: o banco inteiro é recriado do zero num banco descartável e comparado com o principal.

## Views: as regras moram no banco

Uma **view** é uma consulta salva com nome, que se usa como se fosse uma tabela. As views do projeto formam cadeias: cada uma usa as anteriores. Os mapas e a análise do El Niño leem as do fim; o painel, desde a Sprint 8, lê as tabelas do dbt, que aplicam as mesmas regras (capítulo 9).

| Arquivo | O que as views fazem |
|---|---|
| `sql/04_views.sql` | Das horas ao mês, à climatologia, às anomalias e ao controle de qualidade (capítulo 4) |
| `sql/05_views_espaciais.sql` | Regiões desenhadas pela união dos municípios e a chuva de cada região, para os mapas (capítulo 7) |
| `sql/06_views_enso.sql` | Chuva diária, fases do El Niño, chuva por estação do ano e índices de extremos (capítulo 6) |

### View materializada

Uma view comum recalcula tudo a cada consulta. Uma **view materializada** guarda o resultado pronto, como uma tabela, e só muda quando alguém manda atualizá-la (`REFRESH MATERIALIZED VIEW`). Ela troca atualização automática por velocidade.

O projeto materializa duas bases: a chuva mensal (2.468 linhas, em vez de somar 3,6 milhões de horas a cada clique no QGIS) e a chuva diária (74.898 linhas). A anomalia regional caiu de 21 s para 0,4 s. A carga (`etl/load_measurements.py`) atualiza as duas e roda `ANALYZE`, que grava as **estatísticas** que o planejador do PostgreSQL usa para escolher como executar cada consulta. Sem o `ANALYZE`, a consulta ainda levava 7 s.

Um efeito colateral, descoberto na Sprint 7: o conector de PostgreSQL do **Power BI não enxerga views materializadas** na navegação. A solução da época foi uma consulta nativa ([ADR 0007](../decisoes/0007-mapas-no-qgis.md#revisão-17122026-o-power-bi-e-a-view-materializada)); na Sprint 8, a tabela que dependia dela saiu do painel, porque nenhum visual a usava.

## Padrões de SQL que se repetem

- **`SET client_encoding = 'UTF8'`** no topo de todo script: o `psql` do Windows lê os arquivos como WIN1252 por padrão e corromperia os acentos.
- **CTEs** (`WITH etapa AS (...)`): a consulta é dividida em etapas nomeadas e se lê de cima para baixo.
- **`COMMENT ON`** em toda tabela e view: a regra fica documentada dentro do próprio banco e reaparece no QGIS.
- **`WHERE` × `HAVING`:** o `WHERE` filtra linhas antes de agrupar; o `HAVING` filtra grupos depois. Exigir 5 anos numa climatologia é um `HAVING count(*) >= 5`.
- **Funções de janela** (`OVER`): calculam sobre um conjunto de linhas sem colapsá-las, como o acumulado do ano mês a mês: `sum(chuva_mm) OVER (PARTITION BY regiao, ano ORDER BY mes)`.
- **Técnica das ilhas:** para achar sequências seguidas (episódios de El Niño, dias secos seguidos), subtrai-se de cada linha a sua posição na sequência. Linhas consecutivas do mesmo grupo dão a mesma diferença, que vira o rótulo da "ilha". Sobre datas: `dia - row_number() OVER (ORDER BY dia)::int`.
- **`NULLIF(x, 0)`**: evita divisão por zero devolvendo `NULL`.
- **Tipos para o Power BI:** colunas calculadas saem como `double precision`. Divisões em `numeric` geravam mais de 28 dígitos, que o Power BI mostrava como `[Error]`.

## PostGIS em uma página

- **`ST_Within(ponto, polígono)`**: liga cada estação ao município que a contém.
- **`ST_Union`**: é o `GROUP BY` do espaço. Junta os polígonos dos municípios de uma região e apaga as fronteiras internas.
- **`ST_Dump` e `ST_Collect`**: separam um multipolígono em partes e juntam de volta. Foi assim que as ilhas de Trindade e Martim Vaz, a 1.100 km da costa, saíram do mapa.
- **`ST_Area(geom::geography)`**: a conversão para `geography` calcula a área sobre o elipsoide, em m². Sem ela, sairia em "graus quadrados", sem sentido físico.
- **`ST_SimplifyPreserveTopology`**: tira vértices a menos de ~100 m sem criar geometrias inválidas. A camada das macrorregiões caiu de 1,6 milhão para 88 mil vértices.

> **Para fixar.** A chuva média anual do estado mudou de 1.230,0 para 1.231,9 mm quando entrou novembro de 2026. Um único mês pode mudar uma média de 20 anos?
>
> *Resposta:* pode, e deve. A média de novembro é a média de todos os novembros válidos, e novembro de 2026 (chuvoso) passou a fazer parte dela. Com cerca de 20 novembros, cada um pesa 1/20. A referência do projeto é viva: cada mês novo a move um pouco.
