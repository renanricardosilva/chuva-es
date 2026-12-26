# 0007 — Mapas da chuva no QGIS

- **Data:** 2026-12-07
- **Status:** aceita; complementada em 2026-12-12 pelas cores, classes e temas dos três mapas e pela view materializada (ver [Revisão](#revisão-12122026-os-três-mapas-e-o-desempenho)); em 2026-12-17, pela leitura da view materializada no Power BI (ver [Revisão](#revisão-17122026-o-power-bi-e-a-view-materializada))
- **Relação:** aplica a [ADR 0004](0004-convencoes-de-agregacao.md) aos mapas; implementada nas views de `sql/05_views_espaciais.sql` (#85) e no projeto `qgis/chuva-es.qgs` (#86)

## Contexto

A Etapa 5 do roteiro são mapas no QGIS: a rede de estações, a chuva média e a anomalia de um ano. O banco tem os limites dos **municípios** (malha do IBGE, SIRGAS 2000, EPSG:4674), mas não os das micro e macrorregiões.

Quatro achados pesam na decisão:

- **Rede esparsa e desigual** (ADR 0004): 13 estações para cerca de 46 mil km². A Metropolitana tem 5; a microrregião Central Sul não tem nenhuma.
- **Relevo:** o ES vai do nível do mar ao Caparaó (Pico da Bandeira, 2.892 m), e a chuva acompanha o relevo. Entre as microrregiões, a climatologia vai de 1.015 mm por ano (Noroeste) a 1.604 mm (Central Serrana).
- **Ilhas na malha do IBGE** (exploração com `ST_Dump`, 07/12/2026): o município de Vitória inclui o arquipélago de **Trindade e Martim Vaz**, a cerca de 1.100 km da costa (5 partes, 10,7 km²). Com ele, a extensão do mapa vai de −41,9° a −28,9° de longitude, e o estado ocupa uma faixa estreita do mapa. Há ainda 78 ilhas costeiras, que somam 1,3 km² e ficam a menos de 1° da costa. A ilha de Vitória não é uma parte separada: o limite municipal passa pela água e a liga ao continente.
- **Custo das views:** uma view não guarda o resultado; o `ST_Union` dos 78 municípios é refeito a cada consulta. Medição (07/12/2026, `\timing` no `psql`): ~0,95 s para as macrorregiões e ~0,8 s para as microrregiões, com 122 mil vértices. No QGIS, a espera não foi perceptível.

## Decisão

1. **O que o mapa mostra:** as **regiões** (micro e macro), com os valores das views do painel (a climatologia regional da ADR 0004, item 7; a chuva anual é a soma das 12 médias mensais), e as **estações** como pontos, com a chuva anual de cada uma. Não há superfície interpolada. A região sem estação fica **sem valor** e aparece no mapa como "sem dado" (Central Sul). O mapa e o painel mostram os mesmos números.
2. **Limites das regiões:** dissolvidos a partir dos municípios com `ST_Union`, em views (`vw_microrregiao_mapa` e `vw_macrorregiao_mapa`), cada uma com um id único para o QGIS. São **views comuns**, e não materializadas.
3. **Ilhas:** a geometria das regiões fica só com as partes a oeste de −39° de longitude (`ST_Dump` e `ST_XMin`). Saem as ilhas oceânicas de Trindade e Martim Vaz; as ilhas costeiras ficam. O critério é a distância: entre −40,1° e −29,3° não há terra.
4. **Área:** `area_km2` é a área do que está desenhado, sem as ilhas oceânicas (46.063,8 km² no estado; a área oficial do IBGE é 46.074,4 km²). É calculada no banco sobre o elipsoide (`geography`), independentemente do SRC do mapa.
5. **Sistema de referência:** os dados ficam no banco em **EPSG:4674** (SIRGAS 2000, em graus), como a malha do IBGE. O projeto do QGIS usa **EPSG:31984** (SIRGAS 2000 / UTM zona 24S, em metros), e o QGIS reprojeta ao desenhar. O ES inteiro está na zona 24 (de −42° a −36°).
6. **Conexão e arquivo do projeto:** o projeto guarda só o serviço `chuva_es`; o endereço do banco e a senha ficam em `pg_service.conf` e `pgpass.conf`, no perfil do Windows, fora do repositório ([`docs/ambiente.md`](../ambiente.md)). O projeto é salvo em **`.qgs`** (XML), junto com o `chuva-es_attachments.zip`, que guarda o banco de estilos do projeto.

## Alternativas consideradas

- **Superfície contínua interpolada** (inverso da distância ou krigagem), forma comum em atlas de chuva:
  - a rede é esparsa e desigual, e o interpolador estimaria valores onde não há medição (toda a Central Sul) com aparência de precisão;
  - o inverso da distância ignora o relevo, que é justamente o que mais diferencia a chuva no ES;
  - os valores por região deixariam de bater com os do painel;
  - uma superfície estimada exige validação cruzada, o mesmo tipo de teste da #64;
  - o foco desta etapa é montar a estrutura dos mapas (views, projeto, conexão e layout), e não um novo método de estimativa.
- **Polígonos de Thiessen** (a área mais próxima de cada estação): os limites seriam artificiais, sem relação com as regiões administrativas, e uma única estação representaria áreas enormes no Norte.
- **Mapa por município:** só 13 dos 78 municípios têm estação. Com o valor da região repetido em cada município, o mapa seria igual ao das regiões, com mais linhas.
- **Limites das regiões de outra fonte** (um arquivo pronto de micro e macrorregiões): poderia não coincidir com a malha municipal do banco. Dissolver os próprios municípios garante que a soma das áreas confira e que cada região tenha exatamente os municípios usados nas views do painel.
- **View materializada:** o desenho seria instantâneo, mas o resultado precisaria de `REFRESH MATERIALIZED VIEW` depois de cada carga de dados; esquecer esse passo deixaria o mapa com uma chuva antiga, sem aviso. O custo medido não foi perceptível no QGIS.
- **Manter as ilhas oceânicas:** a extensão do mapa ficaria tomada pelo oceano.
- **Recorte por retângulo** (`ST_Intersection` com uma caixa): cortaria polígonos que atravessam a linha. O `ST_Dump` mantém cada parte inteira ou a retira inteira.
- **Quadro de detalhe com o arquipélago**, como nos mapas do IBGE: é a solução cartográfica mais completa, mas exige trabalho extra de layout. Fica como evolução; a malha completa continua no `dim_municipio`.
- **Retirar também as ilhas costeiras sem moradores:** a malha não informa quais ilhas são habitadas, e um corte por área mínima poderia retirar ilhas habitadas, como a Ilha do Boi e a Ilha do Frade. As ilhas costeiras não afetam a extensão do mapa.
- **Área oficial do IBGE, com as ilhas oceânicas:** coincidiria com o número oficial, mas não com o que está desenhado. A diferença é de 10,7 km² (0,02% do estado).
- **Projeto em EPSG:4674 (graus):** o QGIS desenha 1° de longitude com o mesmo tamanho de 1° de latitude, mas na latitude do ES 1° de longitude é cerca de 6% menor (cos 19,6° ≈ 0,94); o estado aparece esticado no sentido leste–oeste, e a barra de escala sai em graus. Medido nos prints do QGIS: a razão largura/altura do estado passou de 0,649 (graus) para 0,607 (UTM).
- **Projeções para o Brasil inteiro** (Policônica, Albers): adequadas a áreas extensas. Para um estado contido numa zona UTM, a UTM é o padrão e tem distorção menor.
- **Projeto `.qgz`** (padrão do QGIS): é um arquivo zip, e o Git não mostra o que mudou.
- **Credenciais no banco de autenticação do QGIS:** a senha ficaria criptografada, mas a solução serviria só ao QGIS; o serviço também atende o `psql`.

## Consequências

- O mapa e o painel mostram os mesmos números.
- O mapa é grosseiro: a variação dentro de cada região, como a do relevo na Central Serrana, não aparece. Os pontos das estações mostram os valores locais.
- A Central Sul aparece sem dado até ganhar uma estação ou um método de preenchimento.
- Cada redesenho do QGIS refaz o `ST_Union` (cerca de 1 s por camada de regiões). Se os mapas ficarem lentos, as views passam a materializadas, e o `REFRESH` entra na receita do README.
- Quem clonar o repositório precisa configurar o serviço `chuva_es` (`docs/ambiente.md`); sem ele, o projeto abre sem dados.
- O `.qgs` registra quem salvou e quando (`saveUser`, `saveDateTime`), e essas linhas mudam a cada salvamento.
- **Evoluções previstas:**
  - cores e classes dos mapas de chuva média e de anomalia (revisão desta ADR);
  - quadro de detalhe com Trindade e Martim Vaz;
  - superfície contínua a partir de produtos que combinam satélite e estações (como o MERGE, do CPTEC/INPE) ou de interpolação que considere o relevo, depois da validação cruzada (#64);
  - views materializadas, se o desempenho exigir.

## Revisão (12/12/2026): os três mapas e o desempenho

### O que mudou

Os três mapas da Etapa 5 ficaram prontos (#78, #79 e #80), e com eles as escolhas de cor e de classe que a decisão original deixou para depois. No mapa da anomalia, o gatilho da decisão 2 disparou: cada clique no QGIS levava de 30 a 60 segundos, porque as views da anomalia recalculavam toda a cadeia a partir das 3,6 milhões de medições horárias.

### Decisão

1. **Cada mapa responde a uma pergunta, e o título diz a resposta** (o achado, e não o tema):

   | Mapa | Pergunta | Título publicado |
   |---|---|---|
   | Rede de estações | Onde o ES é monitorado, e onde não é? | Noroeste e Central Sul sem estação automática operante |
   | Chuva média anual | Onde chove mais no ES? | Chove até 60% mais na serra central do que no noroeste |
   | Anomalia de um ano | Como o ano se comparou com a média? | Em 2015, choveu 40% menos que a média no Espírito Santo |

2. **Uma variável visual para cada mensagem.** No mapa da rede, a cor mostra as microrregiões pelo número de estações **operantes hoje** (0, 1 ou 2, numa rampa cinza-azulada, com o zero em branco), e o preenchimento mostra a situação de cada estação (cheio: operante; vazado: em pane; vazado cinza: fora do catálogo do INMET). A legenda diz "fora do catálogo", e não "desativada", porque a situação oficial é desconhecida.
3. **Azul e âmbar ficam reservados para chuvoso e seco** em toda a plataforma, como no painel. A chuva média usa uma rampa sequencial de azuis (mais azul, mais chuva); a anomalia, uma rampa divergente âmbar–cinza–azul, com o cinza no centro.
4. **Classes de limites redondos**, escolhidas à mão, e não quantis nem quebras naturais: são fáceis de ler e não mudam quando chegam dados novos.
   - Chuva média: menos de 1.100, 1.100 a 1.250, 1.250 a 1.400 e 1.400 mm ou mais.
   - Anomalia: −30% ou menos, −30% a −10%, perto da média (−10% a +10%, o mesmo limite das cores do painel), +10% a +30% e +30% ou mais.
5. **Região sem dado em cinza hachurado** (Central Sul), diferente da classe mais clara. A simbologia é baseada em regras, porque o renderizador graduado não desenha valores `NULL`.
6. **Os valores das estações vão escritos ao lado de cada ponto**, em vez de símbolos proporcionais: a amplitude da chuva entre estações é pequena (menos do dobro), e a cor da região já mostra a magnitude. Os números revelam o que a média regional esconde: 380 mm de diferença dentro do Litoral Sul e 375 mm na Sudoeste Serrana, entre estações a 32 km uma da outra. Na anomalia, um asterisco marca o ano com menos de 12 meses válidos na estação.
7. **Mapa da anomalia parametrizado** pela variável do projeto `@ano_mapa`: o mesmo layout gera qualquer ano. O título e o subtítulo são calculados por expressão, a partir do nível "estado" da `vw_anomalia_mensal_regiao`, o mesmo número do painel. Publicado: 2015.
8. **Um estilo por mapa em cada camada e um tema do mapa por layout** (Rede de estações, Chuva média anual, Anomalia anual): cada layout segue o seu tema, e mudar um mapa não muda os outros.
9. **Desempenho (substitui, para a base, a decisão 2):**
   - `vw_chuva_mensal_estacao` passa a ser uma **view materializada**, com índice único em (estação, mês) e `ANALYZE`; as outras views continuam comuns e passam a ler 2.457 linhas prontas;
   - o `etl/load_measurements.py` faz o `REFRESH` e o `ANALYZE` no fim de cada carga, para que a view nunca fique desatualizada sem aviso;
   - a geometria das micro e das macrorregiões é **generalizada** com `ST_SimplifyPreserveTopology` (0,001°, cerca de 100 m, invisível em 1:2.000.000, em que 1 mm equivale a 2 km); a área continua calculada sobre a geometria completa.

### Medição (12/12/2026, `\timing` no `psql`)

| Consulta | Antes | Depois |
|---|---|---|
| Chuva mensal por estação | 2.564 ms | 2 ms |
| Anomalia regional (página 2 do painel) | 20.838 ms | 401 ms |
| Camada das macros da anomalia | 15.469 ms (1,6 milhão de vértices) | 1.421 ms (88 mil vértices) |
| Camada das estações da anomalia | 12.478 ms | 1.540 ms |

### Alternativas consideradas

- **Quantis ou quebras naturais (Jenks):** limites "quebrados", instáveis com 9 regiões e diferentes a cada atualização dos dados.
- **Símbolos proporcionais nas estações:** pouca diferença visual entre os tamanhos e a mesma informação da cor da região, em dobro.
- **Renderizador graduado:** não desenha a região sem dado; ela viraria um buraco no estado.
- **Camadas duplicadas, uma para cada mapa:** funcionaria, mas cada correção teria de ser feita em várias cópias da mesma camada.
- **Materializar só as views do mapa da anomalia:** resolveria o mapa, mas deixaria o painel lento (a anomalia regional, de 21 s, alimenta a página 2) e exigiria dois `REFRESH`.
- **Calcular o controle de qualidade uma vez só, com uma CTE `MATERIALIZED`:** testado e descartado. O `EXPLAIN ANALYZE` mostrou que a lentidão restante vinha da falta de estatísticas da view materializada recém-criada, e não do controle de qualidade; com o `ANALYZE`, a consulta caiu para 0,4 s sem a CTE.
- **Ano fixo no mapa da anomalia:** mais simples, mas um mapa novo exigiria refazer simbologia, rótulos e título.

### Consequências

- O `04_views.sql` recria a view materializada com `CASCADE`, apagando também as views espaciais: depois dele, é preciso rodar sempre o `05_views_espaciais.sql` (receita do README).
- Uma carga de dados por outro caminho que não o `load_measurements.py` precisa ser seguida de `REFRESH MATERIALIZED VIEW vw_chuva_mensal_estacao;` e `ANALYZE vw_chuva_mensal_estacao;`.
- O painel do Power BI fica mais rápido na atualização, sem mudança nos números. *(Não testado em 12/12: na primeira atualização, em 17/12, o painel não encontrou a view. Ver a revisão de 17/12/2026.)*
- O mapa do layout guarda uma imagem em cache: depois de mudar o `@ano_mapa`, é preciso atualizar o layout.
- **Evoluções previstas:** a camada das estações da anomalia (1,5 s) pode ser otimizada se incomodar; um quadro de detalhe com Trindade e Martim Vaz; mapas de outros anos (2014, 2016, 2022, 2023) a partir do mesmo layout.

## Revisão (17/12/2026): o Power BI e a view materializada

### Contexto

Na primeira atualização do painel depois desta ADR, com os dados de novembro de 2026 (#109), a tabela "Chuva mensal (estação)" falhou com o erro "A chave não correspondia a nenhuma linha na tabela". O Power BI lia a `vw_chuva_mensal_estacao` pela navegação do conector de PostgreSQL, e esse conector lista as tabelas e as views comuns, mas não as views materializadas. É uma limitação conhecida, com pedido aberto no fórum de ideias da Microsoft. O painel não era atualizado desde 12/12, e os dados guardados no arquivo esconderam o problema.

### Decisão (PO, 17/12/2026)

A tabela "Chuva mensal (estação)" passa a ler a view por **consulta nativa**: `PostgreSQL.Database("localhost", "ambiental_es", [Query = "SELECT * FROM public.vw_chuva_mensal_estacao"])`. O banco não muda.

### Alternativas consideradas

- **View comum por cima da materializada** (a materializada renomeada para `mv_chuva_mensal_estacao`, e a `vw_chuva_mensal_estacao` como `SELECT *` dela): o painel não mudaria, e qualquer ferramenta enxergaria a view. Ficou para depois, porque mexeria no `04_views.sql`, na carga, no README e na receita, e o Power BI é hoje a única ferramenta com essa limitação.
- **Mudar a tabela do painel para outra view comum:** descartada, porque mudaria as colunas do modelo e as medidas.

### Consequências

- Na primeira atualização, o Power BI pede a aprovação da consulta nativa.
- Toda view materializada que o painel passar a ler precisa do mesmo ajuste. Se forem várias, a alternativa da view comum por cima passa a valer a pena (evolução prevista).
- Depois de mudar uma view usada pelo painel, a conferência inclui **atualizar o painel**, e não só medir as consultas no `psql` e no QGIS.

## Revisão (26/12/2026): a consulta nativa saiu do painel

As tabelas "Chuva mensal (estação)" e "Estações" foram removidas do modelo do Power BI (#112), porque nenhum visual nem medida as usava. Com elas saiu a consulta nativa da revisão de 17/12/2026: as duas tabelas que restam, "Climatologia regional" e "Anomalia regional", leem views comuns, pela navegação do conector.

- **Conferido em 26/12/2026:** painel atualizado, com os números das duas páginas iguais aos de antes (1.232 mm de chuva média anual e 1.225 mm em 2026, +18%).
- **Se uma página por estação for pedida**, a tabela a usar é a `marts.chuva_mensal_estacao`, do contrato da [ADR 0009](0009-dbt-e-contrato-da-camada-final.md). É uma tabela comum, que o conector enxerga: não precisa de consulta nativa.
- A limitação do conector com views materializadas continua valendo para qualquer view desse tipo.

### O painel passa a ler o contrato (#126)

No mesmo dia, as duas tabelas do modelo trocaram de endereço: de `public.vw_climatologia_mensal_regiao` e `public.vw_anomalia_mensal_regiao` para `marts.climatologia_mensal_regiao` e `marts.anomalia_mensal_regiao` ([ADR 0009](0009-dbt-e-contrato-da-camada-final.md)). As colunas são as mesmas, e os números das duas páginas não mudaram.

- **A favor:** o painel só recebe dados que passaram pelos testes, lê o mesmo número que o boletim e aparece na linhagem do catálogo.
- **Cuidado novo:** as views refletiam a carga na hora; as tabelas de `marts` só mudam com o `dbt build`. Sem ele, o painel atualiza sem erro e mostra o dado antigo. A rotina mensal (`data/reference/README.md`) ganhou esse passo, e a carga avisa no fim quando os dados mudaram.
