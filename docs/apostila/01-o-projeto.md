# 1. O projeto

## O problema

A chuva no Espírito Santo muda muito entre o litoral, a serra e o norte. Numa mesma microrregião, duas estações podem diferir em quase 400 mm por ano, por causa do relevo. Mesmo assim, a rede de estações automáticas do INMET no estado é esparsa: **13 estações** na série de 2006 a 2026, das quais 11 estão no catálogo oficial e só 9 operavam em dezembro de 2026, para cerca de 46 mil km².

Os dados existem, mas chegam em arquivos anuais por estação, hora a hora e com falhas frequentes. Nenhum produto pronto responde, **por região do ES**, a perguntas simples como "este ano está mais seco ou mais chuvoso que o normal?" ou "em que meses mais chove aqui?".

O chuva-es transforma essas medições horárias em informação de chuva por região, num banco de dados, num painel do Power BI e em mapas no QGIS.

## Para quem

- **Gestão pública (SEAMA):** dados para embasar decisões sobre estiagem, chuva intensa e mudanças climáticas.
- **Sociedade:** informação aberta para pesquisadores, jornalistas, turistas e a população.

O projeto também é o começo de algo maior: um **banco de dados ambientais do ES**, capaz de receber outras fontes e variáveis, e uma **plataforma única** de painéis públicos.

## Histórias de usuário

Uma história de usuário descreve uma necessidade do ponto de vista de quem usa: *"Como [quem], quero [o quê], para [por quê]"*. Ela obriga a pensar no uso antes da tecnologia.

| # | História | Quem | Situação |
|---|---|---|---|
| 1 | Comparar o acumulado do ano com a média histórica da macrorregião escolhida | Gestor da SEAMA | Entregue (página 2 do painel) |
| 2 | Ver em que meses mais chove e menos chove na região | Morador ou turista | Entregue (página 1 do painel) |
| 3 | Saber se a chuva do ano está acima ou abaixo do normal, em percentual, com fonte e data | Jornalista | Entregue (página 2 do painel) |
| 4 | Acompanhar a chuva hora a hora das últimas 24 horas | Gestor da SEAMA | Suspensa: depende da API do INMET ([ADR 0002](../decisoes/0002-acesso-aos-dados.md)) |

## Limites declarados

Um bom produto de dados diz o que **não** consegue fazer:

- **Rede esparsa:** chuvas muito localizadas podem não ser registradas. A chuva em grade (capítulo 10) cobre o estado inteiro, mas ameniza os temporais. A tragédia de Mimoso do Sul, em março de 2024, aconteceu longe de qualquer estação automática e não aparece entre as maiores chuvas da série.
- **Variabilidade, não tendência:** com cerca de 20 anos de dados automáticos, o projeto mostra como a chuva varia de um ano para outro, mas não sustenta afirmações sobre **tendências climáticas**, que exigem séries de 30 anos ou mais.
- **Média do período, não normal climatológica:** a referência é a média de 2006 a 2026, e não a normal oficial de 1991 a 2020 (capítulo 4).

## O roteiro

O projeto foi dividido em etapas, e cada etapa em uma ou mais sprints de uma semana (capítulo 8):

| Etapa | O que é | Situação (jan/2027) |
|---|---|---|
| 0 | Fundação: repositório, documentação e sonda do INMET | Concluída |
| 1 | Entendimento dos dados (estação de Vitória, A612) | Concluída |
| 2 | Extração e transformação (ETL) | Concluída, série de 2006 a nov/2026 |
| 3 | Modelagem e banco de dados | Concluída |
| 4 | Robô diário de atualização | Suspensa (sem a API do INMET) |
| 5 | Mapas no QGIS | Concluída |
| 6 | Do QGIS ao código (PostGIS) | Não iniciada |
| 7 | Painel no Power BI | Páginas 1 e 2 prontas |
| 8 | Validação e aplicação com os usuários | Não iniciada |
| 9 | A chuva de cada município: grade diária, nuvem e previsão de um centro oficial (capítulo 10) | Em andamento, desde a Sprint 9 |
| — | Análises complementares (El Niño e La Niña; machine learning; climograma) | Concluídas nas Sprints 7 e 8 |
| — | Camada final do banco, com dbt, testes e catálogo (capítulo 9) | Concluída na Sprint 8 |

## A arquitetura em uma frase

**Todo dado passa pelo banco.** Os arquivos brutos entram pelo ETL em Python; as regras (fuso horário, completude, média do estado, anomalia) ficam no banco, em views SQL e, desde a Sprint 8, em modelos do dbt (capítulo 9); o Power BI e o QGIS só leem resultados prontos. Assim, cada regra é escrita uma vez e vale para o painel e para o mapa. A chuva em grade é calculada na nuvem e também chega ao contrato do banco antes de ser usada por um produto (capítulo 10).

| Camada | Tecnologia |
|---|---|
| ETL | Python (pandas, geopandas, SQLAlchemy, psycopg) |
| Banco | PostgreSQL 18 com PostGIS 3.6 |
| Transformação e testes | dbt (capítulo 9) |
| Nuvem | Google Cloud (Storage e BigQuery) e GitHub Actions (capítulo 10) |
| Análises | Jupyter (pandas, NumPy, scikit-learn, matplotlib) |
| Painel | Power BI Desktop, salvo como projeto `.pbip` |
| Mapas | QGIS, salvo como `.qgs` |
| Gestão | Git e GitHub (issues, milestones, quadro, PRs) |

> **Para fixar.** Por que o painel não calcula a média do estado em DAX, se o Power BI sabe fazer isso?
>
> *Resposta:* porque o mapa do QGIS também precisa dela. Se a regra estivesse no painel, o mapa teria de repeti-la, e as duas versões poderiam divergir. No banco, ela é escrita uma vez.
