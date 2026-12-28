# Concepção: a chuva de cada município

Revisão da concepção do projeto, de 28/12/2026 (#145). A primeira versão, com as personas e as histórias de usuário, está no [README](../README.md#visão-do-produto) e continua valendo para o painel. As fontes e o desenho técnico estão na [ADR 0010](decisoes/0010-chuva-em-grade-e-previsao.md).

## A promessa

> Quanto choveu em cada município do Espírito Santo, dia a dia, comparado com o normal, ao lado do que os centros oficiais previam. Sem previsão própria e sem alerta.

## O problema

O projeto mede a chuva em 13 estações do INMET, e só 11 funcionam hoje. Em novembro de 2026, 4 dessas 11 não tiveram dados suficientes, e as macrorregiões Central e Norte dependeram de uma estação cada. A maioria dos 78 municípios nunca teve uma estação automática do INMET, e o dado chega uma vez por mês.

Uma grade diária de satélite combinado com pluviômetros cobre o estado inteiro. Ela não substitui a estação: responde onde a estação não existe.

## Para quem

| Quem | O que quer saber |
|---|---|
| Gestores da Seama | Como foi a chuva em cada região e município, sem esperar o mês fechar |
| Jornalistas | Quanto choveu no município da notícia, e se isso foi muito ou pouco |
| Pesquisadores e estudantes | Uma série diária por município, com método e código abertos |
| Moradores | Como está a chuva do seu município em relação ao normal |

São hipóteses: falta confirmá-las em conversa com usuários (Etapa 8, #103).

## O que promete

1. **Chuva observada por município, micro e macrorregião**, todos os dias, desde 1998.
2. **A comparação com o normal**, sempre com o período de referência escrito ao lado.
3. **O erro da grade no ES**, medido contra as estações e publicado, mesmo que seja grande.
4. **A previsão de um centro oficial**, com crédito, e a conferência depois: o que era previsto e o que choveu.

## O que não promete

- **Previsão própria.** O projeto mostra a previsão do centro que a produziu e não a altera. A elaboração de previsões está entre as atribuições do meteorologista na [Lei nº 6.835/1980](https://www.planalto.gov.br/ccivil_03/leis/1980-1988/l6835.htm).
- **Alerta.** Alertas são da Defesa Civil, do Cemaden e do INMET.
- **A chuva de um bairro ou de uma encosta.** Cada célula tem cerca de 10 km. Um temporal localizado aparece diluído ou não aparece.
- **Tendência climática.** A série começa em 1998 e ainda não completa 30 anos.

## Quem já faz, e o que este projeto acrescenta

| Quem | O que já faz | O que este projeto acrescenta |
|---|---|---|
| [CICC El Niño](https://alerta.es.gov.br/boletim-el-nino-2026-27) (Governo do ES) | Boletins com chuva, vazões, captações de água e focos de calor; usa o MERGE do INPE nos mapas de anomalia | Tabela por município, série diária aberta e o erro da grade medido no ES |
| [Incaper](https://meteorologia.incaper.es.gov.br/) | Previsão do tempo, também por município, boletins, mapas, clima de cada município e rede de estações | Cruzamento com a grade e a previsão, com método e código abertos |
| INMET, INPE e ECMWF | As medições, a grade e as previsões | O recorte do ES, por município e região |

O CICC e o Incaper são as fontes oficiais do estado. Este projeto aponta para eles, não os substitui, e não publica avaliação do trabalho de um parceiro sem combinar antes.

## Como saber se deu certo

- A chuva dos 78 municípios se atualiza sozinha, sem passar por um computador pessoal.
- Quem lê sabe quanto confiar no número, porque o erro está publicado.
- Novembro de 2026 está explicado: o 15º boletim do CICC, com o MERGE, calculou cerca de 15 mm **abaixo** da média no estado, e as nossas estações deram 15% **acima** (#149).
