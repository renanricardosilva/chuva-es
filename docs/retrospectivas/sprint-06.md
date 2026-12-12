# Retrospectiva — Sprint 6: Mapas da chuva no ES

- **Período:** 07/12/2026 a 12/12/2026 (6 dias de trabalho, com folga no domingo)
- **Objetivo:** mapas da chuva no ES no QGIS (Etapa 5) — a rede de estações, a chuva média e a anomalia de um ano — e a validação cruzada dos métodos de preenchimento de falhas
- **Resultado:** objetivo atingido, com todo o compromisso entregue (42 pontos); o desafio não foi iniciado

## Revisão: o que foi entregue

- **Views espaciais** (#76): regiões dissolvidas a partir dos municípios (`ST_Union`), sem as ilhas oceânicas de Trindade e Martim Vaz, que esticavam o mapa por 1.100 km de oceano. A área das regiões confere com a do IBGE (46.074,4 km² com as ilhas; 46.063,8 km² no mapa).
- **Projeto QGIS** (#77): conexão pelo serviço `chuva_es`, sem senha no projeto; projeção SIRGAS 2000 / UTM 24S; projeto salvo em `.qgs`, que o Git consegue comparar.
- **Mapa da rede de estações** (#78): a Noroeste, a microrregião mais seca, tem duas estações na série e nenhuma operante; o Norte tem 1 estação operante para 14 mil km².
- **Validação cruzada dos métodos de preenchimento** (#64): 2.171 testes, deixando um mês de fora de cada vez. A ponderação regional (as 3 estações mais próximas) foi o método recomendado: erro praticamente igual ao do IDW, menor erro absoluto e sem viés regional. Revisões das ADRs 0004 e 0006.
- **Mapa da chuva média anual** (#79): chove até 60% mais na serra central do que no noroeste, e estações da mesma microrregião diferem em até 380 mm por ano. Estilos por camada e temas do mapa protegem cada layout.
- **Mapa da anomalia de um ano** (#80): parametrizado pelo ano, com o título calculado pelo banco; publicado para 2015 (−40% no estado). No mesmo PR, o desempenho: base materializada, `REFRESH` e `ANALYZE` automáticos e geometria generalizada; a anomalia regional, que alimenta a página 2 do painel, caiu de 21 s para 0,4 s.
- **ADR 0007 e README** (#81): a decisão dos mapas (07/12) e a revisão com as cores, as classes, os temas e o desempenho (12/12); seção "Mapas no QGIS" no README; Etapa 5 concluída.
- **Fechamento** (#82): receita do README testada do zero em 12/12, igual ao banco principal em 12 conferências; retrospectiva e velocidade.
- **Fora do planejado:** documento detalhado do projeto; a issue #89 (aprendizado de máquina na validação cruzada), criada como desafio a partir de uma ideia surgida na #64.
- **Não iniciado:** o desafio da identidade visual da plataforma (ADR 0008 e aplicação) e a #89.

## As promessas da Sprint 5

1. **Sprint de 6 dias, com um dia de folga planejado:** cumprida. Foi fundamental organizar desse jeito. A terça ficou sem sessão, porque a segunda adiantou o trabalho dela.
2. **Manter o plano por dia e a daily:** cumprida em todas as sessões. O plano foi refeito na quarta, para aproveitar o adiantamento.

## Velocidade

- **Planejado:** 42 pontos de compromisso + 8 de desafio.
- **Entregue:** 42 pontos, todo o compromisso, em 5 sessões (segunda, quarta, quinta, sexta e sábado): **8,4 pontos por sessão**, acima dos 7,2 da Sprint 5.
- **Por sessão:** segunda 10 (A1 e A2), quarta 8 (A3), quinta 8 (#64), sexta 5 (A4, com a A5 quase pronta), sábado 11 (A5, A6 e fechamento).
- **Escopo:** pela segunda sprint seguida, o trabalho acrescentado virou issue (#89). A sessão de sexta foi até depois da meia-noite, por causa do QGIS travado.

## O que funcionou

- **Planning poker:** o tamanho da sprint, no teto da velocidade, foi entregue inteiro.
- **Daily:** cada sessão começou sabendo o que tinha sido feito e o que faltava.
- **Testes e previsões:** prever antes de rodar e conferir depois encontrou a pegadinha das ilhas de Trindade, a Noroeste sem estação operante e a inversão entre os períodos chuvoso e seco na validação cruzada. A receita testada do zero confirmou as mudanças da semana.
- **Medir antes de decidir:** o `\timing` sustentou a decisão de manter as views comuns na segunda e de materializar a base no sábado; o `EXPLAIN ANALYZE` encontrou a causa real da lentidão que sobrou.

## O que travou

- **QGIS sobrecarregado:** na sexta, cada clique no layout da anomalia levava de 30 a 60 segundos, e uma tarefa de 15 minutos levou mais de duas horas. As views recalculavam toda a cadeia a partir das 3,6 milhões de medições horárias, a camada das macros tinha 21 cópias de cada polígono e o título buscava a camada inteira a cada atualização. Resolvido no sábado, com a base materializada e a geometria generalizada.
- **Tropeços de processo no QGIS:** exportar a imagem sem salvar o projeto (quarta); comandos do Git com o QGIS aberto, que mudaram o arquivo do projeto no disco (sexta); esquecer de reabrir o QGIS depois de mudar uma view (sexta).
- **Uma hipótese de desempenho testada antes de medir:** a primeira tentativa de correção (calcular o controle de qualidade uma vez só) não resolveu e custou uma rodada; o `EXPLAIN ANALYZE` mostrou que a causa era a falta de estatísticas da view recém-materializada.

## O que aprendi

- **O histórico das chuvas do ES:** a crise hídrica de 2014 a 2016 (−28%, −40% e −25% no estado), com a Central e a Metropolitana como as mais secas de 2015; a seca concentrada no norte em 2023 e o contraste regional de 2022; o verão mais chuvoso na serra e o inverno mais chuvoso no litoral; e diferenças grandes entre estações próximas, por causa do relevo.
- **QGIS:** conexão pelo serviço, projeção em metros, simbologia baseada em regras, rótulos com obstáculos e posições guardadas no armazenamento auxiliar, layout de impressão, estilos e temas do mapa, variáveis do projeto e expressões no layout.
- **Banco de dados:** `ST_Union`, `ST_Dump`, `DISTINCT ON`, view materializada, estatísticas do planejador e `EXPLAIN ANALYZE`.
- **Ciência de dados:** validação cruzada, vazamento de dados, base de comparação ingênua e a diferença entre viés e precisão (não ter viés não é ser preciso).

## Impacto no plano

- **Etapa 5 concluída.** O painel também ficou mais rápido: a anomalia regional, base da página 2, ficou 50 vezes mais rápida.
- **Candidatos para a Sprint 7:** a análise da chuva anual comparada com os ciclos de El Niño e La Niña; o teste de aprendizado de máquina no preenchimento de falhas (#89); a identidade visual da plataforma de painéis; o climograma; o preenchimento de falhas por ponderação regional nas views.

## O que vou mudar na próxima sprint

- **Ao final de cada dia, avaliar se a pontuação dada às tarefas do dia foi condizente:** se uma tarefa de 5 pontos correspondeu mesmo a 5, ou se a energia e o tempo gastos indicariam outra pontuação. A ideia é calibrar as estimativas com o trabalho real.
- **Registrar essa avaliação na própria issue:** um comentário curto em cada issue trabalhada no dia, como *"estimado 5 · percebido 8: o layout levou o dobro"*. Na retrospectiva, as diferenças viram dados para o planning poker; sem registro, a avaliação do fim do dia se perde até sábado.
- **Fechar o QGIS antes de qualquer comando do Git que troca arquivos** (`switch`, `pull`, `merge`). Foi a causa do aviso de "Project Has Changed on Disk" da sexta.
