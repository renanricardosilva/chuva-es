# 0007 — Mapas da chuva no QGIS

- **Data:** 2026-12-07
- **Status:** aceita; as cores e as classes dos mapas serão decididas junto com os mapas de chuva média e de anomalia, numa revisão desta ADR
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
