# Retrospectiva — Sprint 8: O banco pronto para servir

A retrospectiva olha para o **trabalho**: como a sprint aconteceu e o que muda na próxima. Desde esta sprint, a revisão do produto fica em documento próprio.

- **Período:** 21/12/2026 a 27/12/2026 (7 sessões, com o Natal; o trabalho previsto para a segunda, 28, foi antecipado para o domingo)
- **Objetivo:** levar a camada final do banco para o dbt, com testes de qualidade, catálogo e linhagem publicados, e deixar o banco pronto para o projeto do boletim
- **Resultado:** objetivo atingido; o que foi entregue está na [revisão](../revisoes/sprint-08.md)

## As promessas da Sprint 7

1. **Registrar o tempo do PO à parte:** cumprida nas 12 issues.
2. **Conferir a referência e o painel:** cumprida. As views antigas serviram de referência em cada troca, e o painel foi atualizado, com prints de antes e depois, na #112 e na #126.
3. **Fixar as versões das dependências:** cumprida na #117. A receita instalou as versões fixadas num ambiente novo.

## Velocidade

- **Planejado:** 39 pontos de compromisso + 16 de desafio (18 com a #133).
- **Entregue:** 39 + 13 = **52 pontos em 7 sessões**.
- **Por sessão:** segunda 3, terça 5, quarta 8, quinta 8, sexta 8, sábado 15, domingo 5.

### Calibração (estimado × percebido)

| Issue | Estimado | Percebido | Tempo do PO | Motivo |
|---|---|---|---|---|
| #116 ADR do contrato | 3 | 2 | 5 min | O PO revisou; nenhum ajuste |
| #117 Projeto dbt | 5 | 5 | 40 min | Instalação e dependências |
| #118 Cadeia da chuva | 8 | 5 | 15 min | A regra foi traduzida, e não reinventada |
| #119 Testes | 5 | 5 | 20 min | Os testes que acusavam sem barrar |
| #120 Catálogo | 5 | 5 | 40 min | Publicação automática |
| #121 Registro das cargas | 3 | 5 | 30 min | Mudou duas cargas em uso |
| #122 Prontidão | 3 | 5 | 30 min | Peso de decisão, e não de execução (o assistente percebeu 3) |
| #112 Limpeza do painel | 2 | 2 | 15 min | Como previsto |
| #126 Painel no contrato | 3 | 3 | 15 min | Dois tropeços pequenos no Power Query |
| #133 Valores conferidos | 2 | 2 | 5 min | Como previsto |
| #125 Rx5day | 3 | 3 | 15 min | O tempo a mais foi investigar o recorde de Vitória |
| #127 Climograma | 5 | 3 | 20 min | Reaproveitou a estrutura da chuva |
| #123 Fechamento | 5 | 2 | não informado | Os textos foram preparados pelo assistente |
| **Total** | **52** | **47** | **250 min** (sem a #123) | |

O que os números mostram:

- **O total ficou perto (52 × 47), mas o tempo do PO não acompanha os pontos:** 5 pontos custaram de 20 a 40 minutos, e os 8 da #118, 15.
- **Acima da estimativa:** mudar código em uso (#121) e definir produto (#122).
- **Abaixo:** traduzir ou reaproveitar uma estrutura pronta (#118 e #127), e o fechamento (#123).

## O que funcionou

- **A construção conjunta com a IA**, que o PO considerou fundamental nesta sprint.
- **Os testes, "como sempre".** O dado plantado e o arquivo real acharam dois defeitos antes que chegassem a um produto: testes que acusavam o erro sem impedir a atualização (#119) e a hora repetida do horário de verão tratada como nova (#121).
- **A revisão do PO:** no climograma, os traços do eixo pareciam um sinal de menos. Nenhum teste automático acharia isso.

## O que travou

O PO não se lembrou de nada que tenha atrapalhado. Os registros do dia, porém, guardam alguns tropeços pequenos:

- **O Power BI guarda a lista de tabelas do banco** e não mostrava o esquema novo (#126); e a consulta da anomalia apontou primeiro para a tabela errada. Reabrir o arquivo sem salvar resolveu.
- **A instalação do dbt** levou parte dos 40 minutos da #117.
- **Comandos rodados na pasta errada**, depois de um `cd dbt`.

A diferença entre a memória e os registros é o achado desta retrospectiva: ela deu origem à primeira mudança abaixo.

## O que aprendi

- **dbt**, a ferramenta central da sprint.
- **As chuvas do estado**, com o Rx5day e as conferências dos valores extremos.
- **As temperaturas do estado**, tema novo no projeto, com o climograma.

As previsões que não se confirmaram ajudaram: Alfredo Chaves não lidera o Rx5day, o mês mais quente não é o mais chuvoso e a macrorregião com mais meses secos é a Central, e não o Norte.

## O que vou mudar na próxima sprint

1. **Manter um diário de campo:** ao fim de cada dia, um relato curto do trabalho. Ao longo da semana, ele vira a história da sprint, para consultar no fechamento.
2. **Separar a revisão e a retrospectiva**, cada uma com o que lhe cabe, como no Scrum: a revisão trata do produto, e a retrospectiva, do trabalho. Já começa nesta sprint, em dois documentos.

## Evolução do método

As duas mudanças foram propostas pelo PO também para a skill [solo-scrumban](https://github.com/renanricardosilva/solo-scrumban).
