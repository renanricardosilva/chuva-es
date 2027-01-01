# 2. Os dados do INMET

## Estações automáticas

O INMET (Instituto Nacional de Meteorologia) mantém dois tipos de estação: as **convencionais**, lidas por um observador em horários fixos, e as **automáticas**, que registram sozinhas, hora a hora, chuva, temperatura, umidade, vento e outras variáveis. O chuva-es usa as automáticas ([ADR 0001](../decisoes/0001-fonte-de-dados.md)): o dado é oficial, gratuito, padronizado, horário e cobre quase 20 anos no ES.

As 13 estações da série são as 11 do catálogo oficial (consultado em 14/11/2026) e duas que saíram dele, mas têm dados publicados: Alfredo Chaves (A615, até 2024) e Nova Venécia (A623, até 2022). Cada estação tem um código (A612 é Vitória) e foi ligada ao seu município por uma consulta espacial (capítulo 3).

## Como os dados chegam

O portal de dados históricos do INMET publica **um ZIP por ano**, com um CSV por estação automática do Brasil. O projeto usa os CSVs das estações do ES (`INMET_SE_ES_...`).

- **Download manual:** o portal recusa acesso por script, e a Tabela de Dados tem reCAPTCHA. O projeto **não contorna** essas proteções ([ADR 0002](../decisoes/0002-acesso-aos-dados.md)). A coleta automática só seria possível pela API, que exige um Acordo de Cooperação Técnica com o INMET. Por isso a Etapa 4 (robô diário) e a história 4 (últimas 24 horas) estão suspensas.
- **Dois formatos:** até 2018, o arquivo usa `-9999` para ausência e uma forma de data e hora; de 2019 em diante, outras colunas. O módulo `etl/inmet.py` detecta o formato pelas colunas, pula as 8 linhas de cabeçalho e devolve uma tabela padronizada.
- **Atraso:** o ano corrente é publicado com o mês fechado. Em 13/11/2026, o dado mais recente era de 31/10; em 17/12, de 30/11.
- **Atualização mensal:** a rotina está no [`data/reference/README.md`](../../data/reference/README.md). O cuidado principal: tirar da pasta o arquivo antigo do ano. A carga lê os arquivos em ordem alfabética, e o antigo (`..._A_31-10-2026.CSV`) viria depois do novo (`..._A_30-11-2026.CSV`), desfazendo correções que o INMET tenha feito.

## O horário: UTC

Os registros do INMET estão em **UTC** (Tempo Universal Coordenado), que é 3 horas à frente de Vitória. Isso tem três consequências:

1. **O mês tem de ser fechado no horário local.** A chuva das 21h à meia-noite do último dia do mês, em Vitória, já é do mês seguinte em UTC. Quando o banco foi validado, agrupar em UTC mudava o total de **18 de 60 meses** ([ADR 0004](../decisoes/0004-convencoes-de-agregacao.md)).
2. **O horário de verão** (até 2019) cria dias de 23 e de 25 horas no horário local. O banco guarda tudo em UTC, que é contínuo, e só converte nas views.
3. **O último dia do ano corrente fica incompleto.** O dia 30/11 de Vitória vai até 02:59 UTC de 01/12, hora que só vem no arquivo de dezembro. Até a carga seguinte, esse dia fica com 21 horas.

## Falhas: o dado que não existe

Estações falham, e de jeitos diferentes:

- **Falha geral:** em 2020, quase toda a rede parou por meses.
- **Falha só do pluviômetro:** a estação continua registrando temperatura, mas não chuva. Foi o caso de Santa Teresa em 2017–2018 e de Afonso Cláudio em 2026 (1.804 horas sem chuva e só 4 sem temperatura). A proporção entre as duas ausências é o sintoma.
- **Zero falso:** o pluviômetro para, mas o equipamento grava **zero** em vez de ausência. É o tipo mais perigoso, porque parece seca. Foi o que aconteceu em Nova Venécia, em março de 2021. O controle de qualidade e a regra dos zeros suspeitos, no capítulo 4, existem para isso.

A regra de ouro do projeto: **falta de dado não é seca**. Por isso as horas sem registro são gravadas como `NULL` (capítulo 3), e cada mês tem a sua completude medida (capítulo 4).

> **Para fixar.** Na carga de novembro de 2026, quantas linhas novas entraram na tabela de medições: 30 dias × 24 horas × 2 variáveis × 11 estações × 85% (a proporção de dias completos), ou sem os 85%?
>
> *Resposta:* sem os 85%: 15.840 linhas. A tabela guarda **toda hora que está no arquivo**, inclusive as vazias, como `NULL`. Os buracos ficam guardados como buracos; a completude é medida depois, nas views.
