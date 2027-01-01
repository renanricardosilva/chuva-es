# Apostila do chuva-es

Esta apostila explica o projeto **chuva-es** como um curso: os conceitos que ele usa, os padrões que segue, as decisões que tomou e, sobretudo, **por quê**. Ela foi escrita para quem quer entender o projeto por dentro, seja um colega da SEAMA, uma pessoa avaliando o portfólio ou o próprio autor daqui a um ano.

A apostila não substitui os documentos técnicos. As decisões formais estão nas [ADRs](../decisoes/), o processo está no [`docs/processo.md`](../processo.md), e cada sprint tem a sua [retrospectiva](../retrospectivas/) e, desde a Sprint 8, a sua [revisão](../revisoes/). A apostila costura esses documentos numa leitura em ordem e aponta para eles sempre que um assunto pede mais detalhe.

## Capítulos

| Capítulo | Assunto | O que você vai entender |
|---|---|---|
| [1. O projeto](01-o-projeto.md) | Problema, públicos e roteiro | Que pergunta o projeto responde, para quem e com quais limites |
| [2. Os dados do INMET](02-os-dados-do-inmet.md) | Estações automáticas | De onde vêm os dados, como chegam, em que horário e com que falhas |
| [3. O banco de dados](03-o-banco-de-dados.md) | PostgreSQL e PostGIS | Por que um esquema estrela, formato longo, UTC e ausência como `NULL`; os padrões de SQL |
| [4. Climatologia e anomalias](04-climatologia-e-anomalias.md) | O "normal" e o desvio | Média do período, completude, anomalia como razão, série regional e controle de qualidade |
| [5. Preenchimento de falhas](05-preenchimento-de-falhas.md) | Estimar o que falta | Os métodos clássicos, a validação cruzada, o vazamento de dados e o teste de machine learning |
| [6. El Niño e La Niña](06-el-nino-e-la-nina.md) | Clima e extremos | RONI e ONI, os índices ETCCDI/ClimDex, a estatística da análise e como comunicar o resultado |
| [7. Mapas e painel](07-mapas-e-painel.md) | QGIS e Power BI | Como os resultados viram mapas e painel, e as decisões de visualização |
| [8. O método de trabalho](08-metodo-de-trabalho.md) | Scrum para uma pessoa | Sprints, planning poker, calibração, ADRs, previsões e segurança |
| [9. A camada final](09-a-camada-final-com-dbt.md) | dbt, testes e catálogo | Como as regras viraram modelos testados, com um contrato para quem usa os dados (leia depois do capítulo 3) |
| [10. A chuva de cada município](10-a-chuva-de-cada-municipio.md) | Grade, nuvem e previsão | O que é uma chuva estimada, quanto confiar nela, como ela chega sozinha todo dia e como se confere uma previsão |
| [Glossário](glossario.md) | Termos | Definições curtas, em ordem alfabética |

## Como ler

- **Em ordem**, se você está chegando ao projeto: cada capítulo usa os anteriores.
- **Por assunto**, se você procura um conceito: o glossário aponta o capítulo de cada termo.
- **Os quadros "Para fixar"** no fim dos capítulos trazem perguntas que apareceram de verdade no projeto, quase sempre como previsões feitas antes de rodar uma consulta. Tente responder antes de ler a resposta.

## Edições

A apostila é atualizada no fechamento de cada sprint (regra do [`docs/processo.md`](../processo.md#fechamento-da-sprint), de 16/12/2026).

| Edição | Data | Sprint | O que entrou |
|---|---|---|---|
| 1ª | 19/12/2026 | 7 | Primeira edição, com todo o projeto até a Sprint 7: dados, banco, climatologia, preenchimento de falhas (com o teste de machine learning), El Niño e La Niña, mapas, painel e método |
| 2ª | 27/12/2026 | 8 | Capítulo 9, novo (dbt, testes, contrato, catálogo e registro das cargas); climograma no capítulo 4; Rx5day no 6; painel lendo a camada final no 3 e no 7; tempo do PO e receita em clone limpo no 8; 10 termos no glossário |
| 3ª | 01/01/2027 | 9 | Capítulo 10, novo (chuva em grade, coleta na nuvem, dados abertos e previsão contra observado); zeros suspeitos no capítulo 4; El Niño recalculado no 6; mapa da primavera e a leitura por alguém de fora no 7; 11 termos no glossário |
