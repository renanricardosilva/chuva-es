# CHANGELOG dos dados

O que mudou nos **dados** do banco, quando e a partir de quais arquivos. As mudanças no código ficam no histórico do Git; aqui ficam as cargas que mudaram o conteúdo do banco.

- **Registro automático:** desde a #121, cada arquivo carregado vira uma linha na tabela `manifesto_ingestao`, com o SHA-256, as linhas lidas, novas e alteradas e o período dos dados.
- **Este arquivo:** o resumo comentado das cargas relevantes, a mais recente primeiro. As cargas anteriores à #121 foram reconstituídas das issues, dos PRs e das retrospectivas; as datas são as da entrega, e os hashes da época não foram guardados.
- **Linha de base:** em 24 e 25/12/2026, os 213 arquivos do INMET e os 2 do CPC foram recarregados com o registro ativo. Nenhuma linha nova e nenhuma alterada em 3.594.480 medições e 1.844 valores de índice: o banco era igual aos arquivos guardados, cujos hashes estão no manifesto desde então.

## Cargas

| Data | Fonte | O que entrou | Medições no banco depois | Referência |
|---|---|---|---|---|
| 31/12/2026 | INMET | nenhum dado novo; 7 trechos de zeros suspeitos passam a contar como chuva ausente (`sql/03b_trechos_suspeitos.sql`): 10 meses de estação excluídos e 1 em baixa confiança; no estado, out/2026 passa de 0,92 para 1,04 do normal | sem mudança | #153 |
| 30/12/2026 | CPTEC/INPE | chuva em grade por município e região, de 02/01/1998 a 29/12/2026: 984.777 linhas diárias, 1.116 de normais e 32.364 mensais, em tabelas próprias (`marts.grade_*`) | sem mudança | #150 |
| 17/12/2026 | INMET | novembro de 2026, nas 11 estações com arquivo de 2026: +15.840 linhas; CSVs do ano trocados pelos que vão até 30/11 (213 arquivos no total) | 3.594.480 | #109 |
| 14/12/2026 | CPC/NOAA | índices RONI e ONI, de DJF 1950 a SON 2026: 922 trimestres móveis cada, obtidos em 14/12 | sem mudança | #105 |
| 22/11/2026 | INMET | série histórica de 2006 a 2018: +1.892.688 linhas | 3.578.640 | #29 |
| 19/11/2026 | INMET | primeira carga das medições: 2019 a outubro de 2026, 13 estações, com a A615 e a A623, ausentes do catálogo | 1.685.952 | #26 |
| 18/11/2026 | IBGE e Lei 9.768/2011 | 78 municípios (Malha Municipal 2025), 10 microrregiões e 4 macrorregiões | nenhuma ainda | #25 |
| 17/11/2026 | INMET | estações automáticas do catálogo obtido em 14/11 | nenhuma ainda | #24 |

## Como consultar

Última carga de cada fonte (modelo do dbt, atualizado sozinho por ser uma view):

```sql
SELECT * FROM intermediate.int_ultima_carga;
```

Arquivos que mudaram valores que já estavam no banco (o INMET e o CPC revisam dados publicados):

```sql
SELECT executado_em, arquivo_origem, linhas_novas, linhas_alteradas
FROM manifesto_ingestao
WHERE linhas_alteradas > 0
ORDER BY executado_em DESC;
```

## Quando acrescentar uma linha aqui

Depois de uma carga com linhas novas ou alteradas. Uma recarga que não muda nada fica só no manifesto.

O manifesto cobre as cargas de medições e de índices. As de estações e municípios, que são raras, são registradas à mão neste arquivo.
