# Glossário

| Termo | Definição | Capítulo |
|---|---|---|
| **ADR** | *Architecture Decision Record*: registro de uma decisão, com contexto, alternativas e consequências | [8](08-metodo-de-trabalho.md) |
| **AIFS** | O modelo de previsão do ECMWF feito com inteligência artificial | [10](10-a-chuva-de-cada-municipio.md) |
| **Ano hidrológico** | De outubro a setembro (rótulo "2015/16"): a estação chuvosa e o período seco seguinte | [6](06-el-nino-e-la-nina.md) |
| **Anomalia** | Quanto um período fugiu do normal; no projeto, a razão entre a chuva e a climatologia | [4](04-climatologia-e-anomalias.md) |
| **Benjamini-Hochberg** | Correção dos p-valores quando há muitos testes, que controla a taxa de falsas descobertas | [6](06-el-nino-e-la-nina.md) |
| **BigQuery** | O banco de dados do Google Cloud em que a chuva em grade é calculada | [10](10-a-chuva-de-cada-municipio.md) |
| **Bootstrap** | Reamostragem com reposição, para medir a incerteza de um resultado | [5](05-preenchimento-de-falhas.md) |
| **Catálogo de dados** | Dicionário publicado das tabelas e colunas, com fonte, unidade e linhagem | [9](09-a-camada-final-com-dbt.md) |
| **CDD** | *Consecutive Dry Days*: a maior sequência de dias com menos de 1 mm | [6](06-el-nino-e-la-nina.md) |
| **Célula** | Cada quadrado de uma grade; no MERGE, cerca de 10 km de lado | [10](10-a-chuva-de-cada-municipio.md) |
| **Climatologia** | A chuva média de cada mês do calendário | [4](04-climatologia-e-anomalias.md) |
| **ClimDex** | Software e conjunto de regras para calcular os índices de extremos do ETCCDI | [6](06-el-nino-e-la-nina.md) |
| **Climograma** | Gráfico da chuva e da temperatura médias de cada mês | [4](04-climatologia-e-anomalias.md) |
| **Completude** | A fração das horas de um mês que têm registro | [4](04-climatologia-e-anomalias.md) |
| **Contrato de dados** | Promessa de forma e significado estáveis para quem lê as tabelas finais | [9](09-a-camada-final-com-dbt.md) |
| **DataOps** | Práticas de operação de dados: versionamento, testes, integração contínua, linhagem e monitoramento | [9](09-a-camada-final-com-dbt.md) |
| **dbt** | Ferramenta que transforma e testa dados dentro do banco, com modelos em SQL | [9](09-a-camada-final-com-dbt.md) |
| **Delta de Cliff** | Tamanho do efeito entre dois grupos, de −1 a +1 | [6](06-el-nino-e-la-nina.md) |
| **Dia com chuva** | Dia com 1 mm ou mais; na grade, em média no município | [10](10-a-chuva-de-cada-municipio.md) |
| **ECMWF** | Centro Europeu de Previsões Meteorológicas de Médio Prazo, a fonte das previsões | [10](10-a-chuva-de-cada-municipio.md) |
| **ENSO** | El Niño–Oscilação Sul: o aquecimento (El Niño) ou resfriamento (La Niña) do Pacífico equatorial | [6](06-el-nino-e-la-nina.md) |
| **Esquema estrela** | Modelo com uma tabela de fatos cercada de dimensões | [3](03-o-banco-de-dados.md) |
| **ETCCDI** | Grupo da OMM que padronizou os índices de extremos climáticos | [6](06-el-nino-e-la-nina.md) |
| **ETL** | Extração, transformação e carga: o caminho dos arquivos brutos até o banco | [2](02-os-dados-do-inmet.md) |
| **GitHub Actions** | Serviço do GitHub que roda tarefas sozinho, em horário marcado ou a cada mudança no código | [10](10-a-chuva-de-cada-municipio.md) |
| **Grade** | Divisão do território em quadrados, com um valor estimado para cada um | [10](10-a-chuva-de-cada-municipio.md) |
| **Gradient boosting** | Modelo que soma muitas árvores de decisão pequenas, cada uma corrigindo o erro das anteriores | [5](05-preenchimento-de-falhas.md) |
| **Idempotência** | Rodar de novo dá o mesmo resultado, sem duplicar nada | [3](03-o-banco-de-dados.md) |
| **IDW** | Inverso da distância ponderado: média das vizinhas, com mais peso para as mais próximas | [5](05-preenchimento-de-falhas.md) |
| **IFS** | O modelo físico de previsão do ECMWF | [10](10-a-chuva-de-cada-municipio.md) |
| **Linhagem** | O caminho de um dado, da fonte ao produto final | [9](09-a-camada-final-com-dbt.md) |
| **MAE** | Erro absoluto médio | [5](05-preenchimento-de-falhas.md) |
| **Marts** | A camada final do banco, pronta para o uso; o contrato do projeto | [9](09-a-camada-final-com-dbt.md) |
| **Média do período** | A média de 2006 a 2026, usada no lugar da normal climatológica | [4](04-climatologia-e-anomalias.md) |
| **Mediana** | O valor do meio, quando os dados são ordenados; resiste a extremos | [4](04-climatologia-e-anomalias.md) |
| **MERGE** | Chuva diária do CPTEC/INPE, que combina satélite e pluviômetros, desde 1998 | [10](10-a-chuva-de-cada-municipio.md) |
| **Mês seco** | Mês em que a chuva (mm) não passa do dobro da temperatura (°C) | [4](04-climatologia-e-anomalias.md) |
| **Normal climatológica** | Média oficial de 30 anos (hoje, 1991 a 2020) | [4](04-climatologia-e-anomalias.md) |
| **ONI** | Índice clássico do El Niño: anomalia da temperatura do mar na região Niño 3.4 | [6](06-el-nino-e-la-nina.md) |
| **P-valor** | A chance de o acaso produzir uma diferença tão grande quanto a observada | [6](06-el-nino-e-la-nina.md) |
| **Paridade** | Comparação que prova que o código novo dá o mesmo resultado do antigo | [9](09-a-camada-final-com-dbt.md) |
| **Planning poker** | Estimativa em pontos relativos (Fibonacci), votada em separado | [8](08-metodo-de-trabalho.md) |
| **Ponderação regional** | Anomalia média das 3 estações mais próximas × a média da estação: o método de preenchimento escolhido | [5](05-preenchimento-de-falhas.md) |
| **PostGIS** | Extensão espacial do PostgreSQL | [3](03-o-banco-de-dados.md) |
| **Previsão de referência** | A resposta simples que uma previsão precisa vencer para mostrar que ajuda | [10](10-a-chuva-de-cada-municipio.md) |
| **R20mm / R50mm** | Dias com 20 / 50 mm de chuva ou mais | [6](06-el-nino-e-la-nina.md) |
| **RMSE** | Raiz do erro quadrático médio; pune mais os erros grandes | [5](05-preenchimento-de-falhas.md) |
| **RONI** | *Relative ONI*: o Niño 3.4 menos a média dos trópicos; índice oficial do CPC desde 2026 | [6](06-el-nino-e-la-nina.md) |
| **Rx1day** | A maior chuva em um dia | [6](06-el-nino-e-la-nina.md) |
| **Rx5day** | A maior chuva em 5 dias seguidos | [6](06-el-nino-e-la-nina.md) |
| **SIRGAS 2000** | Referencial geodésico oficial do Brasil (EPSG:4674) | [3](03-o-banco-de-dados.md) |
| **Spearman** | Correlação pelas posições (postos) dos valores | [6](06-el-nino-e-la-nina.md) |
| **Teste de permutação** | Embaralha os rótulos dos grupos para ver o que o acaso produz | [6](06-el-nino-e-la-nina.md) |
| **UTC** | Tempo Universal Coordenado, 3 horas à frente de Vitória; o horário dos dados do INMET | [2](02-os-dados-do-inmet.md) |
| **Validação cruzada** | Esconder valores conhecidos, estimá-los e medir o erro | [5](05-preenchimento-de-falhas.md) |
| **Vazamento de dados** | Informação do teste chegando ao treino e inflando o resultado | [5](05-preenchimento-de-falhas.md) |
| **Velocidade** | A soma dos pontos entregues numa sprint | [8](08-metodo-de-trabalho.md) |
| **View materializada** | Consulta com o resultado guardado, atualizada com `REFRESH` | [3](03-o-banco-de-dados.md) |
| **ZCAS** | Zona de Convergência do Atlântico Sul: a faixa de nuvens das chuvas de verão no Sudeste | [6](06-el-nino-e-la-nina.md) |
| **Zero suspeito** | Sequência longa de zeros numa estação enquanto a grade mostra chuva; conta como dado ausente | [4](04-climatologia-e-anomalias.md) |
