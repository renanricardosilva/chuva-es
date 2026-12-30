# 0010 — Chuva em grade (MERGE) e previsão de centros oficiais (ECMWF)

- **Data:** 2026-12-28
- **Status:** proposta (aceita no merge do PR)
- **Relação:** amplia a [ADR 0001](0001-fonte-de-dados.md) (fontes) sem trocar o INMET; segue a divisão de nuvens da [ADR 0009](0009-dbt-e-contrato-da-camada-final.md#revisão-25122026-a-nuvem-de-cada-uso); base das issues #146 a #157 (Sprint 9)

## Contexto

As estações do INMET dão medição direta, mas são poucas e chegam uma vez por mês. A [concepção](../concepcao.md) pede chuva por município, todos os dias, e a previsão de um centro oficial ao lado. São necessárias uma fonte de chuva em grade e uma de previsão, ambas abertas e atualizadas diariamente.

## Decisão

### 1. Observado: MERGE, do CPTEC/INPE

| Item | O que se sabe | Como se sabe |
|---|---|---|
| O que é | satélite (GPM/IMERG) combinado com pluviômetros | [manual do INPE](https://ftp.cptec.inpe.br/modelos/tempo/MERGE/GPM/MERGE_READ-ME.pdf), de 26/05/2025 |
| Grade e período | 0,1° (cerca de 10 km), América do Sul, diário, desde 1998 | manual e [catálogo do INPE](https://data.inpe.br/bdc/stac/v1/collections/prec_merge_daily-1) |
| Bandas | `prec` (mm em 24 h) e `nest` (número de estações usadas em cada célula) | catálogo do INPE |
| Dia | das 13h UTC da véspera às 12h UTC da data | catálogo do INPE |
| Horário de publicação | primeira versão por volta das 13h de Vitória; nova gravação perto das 23h40 | lista de arquivos do servidor, em 28/12/2026 |
| Revisões | os arquivos podem ser regravados depois | pastas de meses anteriores com data posterior ao fim do mês |

O horário foi deduzido assim: o arquivo de 28/12 tinha carimbo de 16h18 quando o relógio de Vitória marcava 15h29, logo o carimbo é UTC. Quase todos os outros dias do mês têm carimbo entre 2h25 e 2h40 UTC do dia seguinte. O catálogo explica as duas gravações: as horas recentes usam a versão rápida do satélite (*GPM-Early*), trocada depois pela *GPM-Late*.

### 2. O dia do MERGE é mantido, com aviso

O dia do MERGE vai das 10h da véspera às 9h da data, em Vitória. O das estações é o dia civil ([ADR 0004](0004-convencoes-de-agregacao.md)). As regras:

- **A grade guarda o dia do INPE**, sem conversão, e toda tabela e todo gráfico dizem isso.
- **Para comparar com as estações, são elas que mudam:** a chuva horária do INMET é somada na janela do MERGE.
- **Falta conferir uma hora:** o catálogo não diz se "13h" marca o começo ou o fim da hora. A #149 testa as duas janelas e fica com a que concorda melhor com as estações.
- **O total do mês tem uma diferença pequena:** a chuva da manhã e da tarde do último dia do mês, depois das 9h, entra no mês seguinte.

### 3. Previsto: IFS e AIFS, do ECMWF

O Centro Europeu publica um subconjunto das suas previsões como [dados abertos](https://www.ecmwf.int/en/forecasts/datasets/open-data): o IFS, modelo físico, e o AIFS, modelo de inteligência artificial, até 15 dias à frente. O projeto recorta a chuva prevista para o ES e guarda, em cada registro, o modelo, a data da rodada e o prazo.

- **O servidor do ECMWF guarda só alguns dias**, mas a documentação informa que [as cópias na AWS, no Azure e no Google Cloud ficam por muito mais tempo](https://confluence.ecmwf.int/plugins/viewsource/viewpagesrc.action?pageId=737572140). Conferido em 28/12/2026: a da AWS começa em janeiro de 2023 (ver a revisão de 29/12).
- **Por isso a ordem muda:** primeiro buscar nas cópias as previsões da primavera de 2026, depois ligar a coleta diária (#151). Se as cópias não tiverem o período, fica só a coleta daqui para a frente.
- **A previsão nunca é alterada.** O recorte e a média por município são do projeto, e isso é dito ao lado do número.

### 4. Licença e crédito

| Fonte | Licença | Como citar |
|---|---|---|
| MERGE | os catálogos do INPE divergem: [CC BY 4.0](https://data.inpe.br/bdc/stac/v1/collections/prec_merge_daily-1) num, [CC BY-SA 4.0](https://data.inpe.br/geonetwork/srv/api/records/cf100514-d1fe-48f7-8ac2-3dcde975e883) no outro | "Chuva: MERGE, CPTEC/INPE (Rozante et al., 2010), recortada e agregada para o ES por este projeto" |
| IFS e AIFS | CC BY 4.0 e termos de uso do ECMWF | "Previsão: ECMWF (IFS ou AIFS, rodada de dd/mm), CC BY 4.0, recortada e agregada para o ES por este projeto" |

O projeto segue a mais exigente das duas licenças do MERGE. Toda tabela publicada que derive dele sai com **CC BY-SA 4.0**: crédito, aviso de que houve alteração e a mesma licença. O código continua com a licença MIT. Esta é a leitura do projeto, e não um parecer jurídico.

### 5. Onde cada coisa fica

| Etapa | Onde |
|---|---|
| Arquivos recortados para o ES e registro da coleta | Google Cloud Storage |
| Grade diária, cálculo por município e modelos dbt | BigQuery |
| Tabelas finais por município e por região | BigQuery **e** o contrato no PostgreSQL (`marts`) |

A regra da ADR 0009 continua: **os produtos leem só o contrato no PostgreSQL**. O Google Cloud calcula, e nenhum produto depende dele. Se a nuvem mudar em fevereiro de 2027, o que se refaz é o cálculo, e não o painel nem o boletim. Tabela nova é compatível com a versão 1 do contrato; as colunas são definidas na #150.

### 6. Validação sem círculo

O INMET está entre os [fornecedores de dados do MERGE](https://ftp.cptec.inpe.br/modelos/tempo/MERGE/GPM/MERGE_READ-ME.pdf). Comparar a grade com as mesmas estações que a alimentaram mostra um acerto maior do que o real. A banda `nest` ajuda: ela diz, a cada dia, se a célula usou alguma estação. A #149 separa os dias e as células com e sem estação e limita a conclusão ao que isso permite, porque a banda não diz **qual** estação foi usada.

## Alternativas consideradas

- **CHIRPS (chuva):** série desde 1981, em grade mais fina. Num [estudo da Ufes na bacia do Santa Maria da Vitória](https://files.abrhidro.org.br/Eventos/Trabalhos/248/XXVI-SBRH0477-2-0-20250805-120806.pdf) (Lima et al., 2025), foi melhor nos totais mensais, e o MERGE, na chuva de cada dia (correlação de 0,66 contra 0,33 no período chuvoso). O estudo comparou os dois com estações da ANA, que também alimentam o MERGE, o que pode favorecê-lo. Como a promessa é diária, o MERGE vem primeiro, e o CHIRPS entra como comparação (#154).
- **IMERG direto da NASA:** é a base do MERGE, sem os pluviômetros brasileiros.
- **ERA5-Land:** série longa e completa, mas a chuva vem de um modelo, e não de medição direta.
- **MERGE horário:** permitiria montar o dia civil. Em maio de 2025, o manual dizia que ele ainda estava sendo atualizado para a versão nova do satélite. Pode ser reavaliado.
- **GFS (previsão):** também aberto. Fica como possível segunda opinião; começar por um centro só mantém a verificação simples.
- **Previsão do INMET, do CPTEC ou do Incaper:** são as referências para o público local e continuam indicadas. Não foi verificado se publicam, em formato aberto, as previsões passadas em grade, necessárias para a verificação.

## Consequências

- **O projeto passa a ter duas chuvas:** a medida nas estações e a estimada na grade. Elas vão discordar, e cada número precisa dizer de qual fonte veio.
- **O boletim ganha a base para uma edição semanal**, que o INMET mensal não permite.
- **Surge uma dependência do servidor do INPE.** A coleta retoma os dias que faltaram, detecta arquivos regravados e espaça os pedidos (#147).
- **O mapa e a tabela por município só são publicados com o erro ao lado** (#149 antes da #152).

## Revisão (28/12/2026): o que os arquivos mostraram

Conferido ao abrir os arquivos do MERGE, na #147:

- **O INPE refaz o passado em lote.** Em 25/11/2026, todos os dias de 1º/10 a 24/11 foram regravados. Por isso a coleta diária confere os últimos quatro meses, e a de segunda-feira, a série inteira. O manifesto registra cada versão: hash, data no servidor, quantas células mudaram e a maior diferença em mm.
- **A primeira carga usa o pacote do INPE** com a série de 1998 a 2024 (3,8 GB), em vez de quase 10 mil pedidos ao servidor. Depois dela, a coleta baixa só os dias que mudaram ou que vieram depois.
- **A série começa em 02/01/1998**, o que combina com a janela do dia: o dia 1º precisaria das horas de 31/12/1997. O arquivo de controle marca 12h UTC, e a data dos arquivos no servidor está em UTC.
- **O recorte tem 950 células** (38 × 25): as que cobrem o ES continental, com uma de folga em volta. Trindade e Martim Vaz ficam de fora.
- **A chuva vem arredondada**, em passos de 0,0625 ou 0,125 mm, conforme o dia.
- **O número de estações vem com o código de outra variável** (pressão ao nível do mar, em Pa), e a célula sem estação vem como ausente, e não como zero. A leitura trata os dois casos.
- **Muitas células do recorte têm estação:** 128, 140 e 179 das 950, em três dias conferidos (2013 e 2026). A rede usada é bem maior que a do INMET. Isso é bom para a qualidade da grade e dificulta a validação independente (#149).

## Revisão (29/12/2026): o que se guarda da previsão

Decidido com o PO na #151, depois de abrir os arquivos do ECMWF:

- **A incerteza entra pelas probabilidades oficiais.** O ECMWF já publica a chance de chover 1, 5, 10, 20 e 50 mm ou mais em 24 horas, calculada com as 50 simulações do conjunto. O projeto guarda esses números sem recalcular. As 50 simulações, com mais de 200 MB por rodada, ficam de fora: elas permitiriam calcular outros limites e a chance para a semana inteira, e as cópias em nuvem guardam o passado, caso seja preciso buscá-las.
- **Só a rodada das 0h UTC**, completa por volta das 5h de Vitória, a tempo de um relatório da manhã.
- **O dia previsto é o mesmo do MERGE.** Na rodada do dia R, a previsão de R+1 vai do prazo de 12 h ao de 36 h, e a última, de R+14, do de 324 h ao de 348 h. As probabilidades são publicadas nessas mesmas janelas, e a comparação dispensa ajuste.
- **Grade de 0,25°** (cerca de 28 km), com 176 pontos em torno do ES. O IFS também é publicado em 0,1° desde 20/10/2026, mas a grade de 0,25° cobre a primavera inteira e serve aos dois modelos.
- **A primeira rodada é a de 08/09/2026**, para que o primeiro dia da primavera (22/09) já tenha previsões de todos os prazos.
- **Duas cópias, com o Google primeiro.** A da AWS recusou pedidos (erro 503) no primeiro teste, problema que outros usuários também relatam no fórum do ECMWF. A coleta usa a do Google e troca de cópia a cada falha.
- **Um defeito do ECMWF é corrigido na leitura.** Desde 21/10/2026, os arquivos de probabilidades do AIFS são três blocos emendados (médias, desvios e probabilidades), e o índice conta cada um a partir do zero. A coleta reconhece o caso pelo tamanho do arquivo e procura onde o bloco das probabilidades começa. Como cada campo é conferido (rodada, variável e período), um deslocamento errado seria recusado. Os 113 dias de 08/09 a 29/12 foram verificados: o IFS não tem o problema.
- **Uma rodada só entra completa**, com os dois modelos. O que falta é buscado na execução seguinte.
- **A falha vira issue**, aberta para o responsável, nas duas coletas (MERGE e previsões).

O horário não é garantido: o GitHub iniciou às 12h04 a primeira coleta automática do MERGE, marcada para 3h17. Nada se perde, porque cada execução retoma o que falta, mas um boletim com hora certa vai precisar de outro agendador.

## Revisão (29/12/2026): da célula ao município, à região e ao estado

Decidido com o PO na #148:

- **Município:** média das células que o tocam, cada uma com o peso da parte do município que ela cobre. Os pesos estão em [`data/reference/pesos_merge_municipio.csv`](../../data/reference/README.md#pesos_merge_municipiocsv).
- **Microrregião, macrorregião e estado: média pela área**, ou seja, a média dos municípios com o peso da área de cada um. O número responde "quanto choveu, em média, sobre este território".
- **É uma regra diferente da usada com as estações.** Na [ADR 0005](0005-media-estadual.md), as quatro macrorregiões pesam o mesmo, porque 13 estações não sustentam uma média pela área, e ela já previa a mudança com dados de satélite. A regra das estações não muda. Em 15/11/2026, a diferença foi de 2,9 mm (pela área) para 3,4 mm (média das macrorregiões), porque choveu mais na Metropolitana, a menor das quatro. Onde os dois números aparecerem, cada um diz a sua regra.
- **Limite no litoral:** a célula da costa mistura terra e mar, e o valor dela é usado inteiro. Nos municípios pequenos, poucas células decidem o resultado: Piúma tem 3, e uma delas pesa 74%.
- **Conferência à mão:** Piúma, em 18/12/2026: 15,875 × 0,2035 + 15,625 × 0,7442 + 11,5 × 0,0523 = 15,46 mm.

## Revisão (30/12/2026): quanto confiar na grade

A grade foi comparada com as 13 estações do INMET, de 2006 a 2026: 63.812 dias e 1.918 meses, sempre com os mesmos dias dos dois lados ([notebook 06](../../notebooks/06-merge-contra-estacoes.ipynb), #149).

![À esquerda, a chuva do mês na grade contra a da estação, com a grade 20% abaixo em média; à direita, a correlação diária cai de 0,92 com pluviômetro na célula para 0,76 sem nenhum por perto](../img/merge-contra-estacoes.png)

| O que se mediu | Resultado |
|---|---|
| Janela do dia (13h UTC da véspera a 12h UTC da data) | confirmada: correlação de 0,89, contra 0,51 no dia do calendário |
| Total de chuva | a grade marca 20% a menos, em média; sempre para menos, de 12% a 27% conforme a estação e de 8% a 33% conforme o ano |
| Período do ano (dias) | 16% a menos de outubro a março; 28% a menos de abril a setembro |
| Volume do mês | quase não muda: de 24% a menos nos meses mais secos a 17% nos mais chuvosos |
| Chuva forte no dia | amenizada: dos dias com 50 mm ou mais na estação, a grade passa de 50 mm em 48% |
| Dia com chuva (1 mm ou mais) | acha 86% deles; 11% dos dias chuvosos da grade foram secos na estação |
| Mês acima ou abaixo do normal | concorda com a estação em 88% dos meses |
| Sem pluviômetro por perto | correlação de 0,76 e 46% a menos de chuva (3.921 dias, quase todos de Linhares e Presidente Kennedy) |

**Novembro de 2026.** Pela grade, choveram 163 mm no estado, 9 mm (5%) abaixo da média de 1998 a 2025. É um mês comum: a variação típica entre anos é de 77 mm, e com a média de 2007 a 2025 o sinal até se inverte (+3 mm). As estações deram 14% acima porque só 7 tinham dados suficientes. Nesses mesmos 7 pontos, e com a mesma regra, a grade dá 8% acima. Marilândia sozinha representou a Central: lá choveu 71% acima da média, e na região inteira, 9% abaixo.

**Decisões do PO:**

1. **O valor do INPE é publicado sem correção**, com o erro ao lado, e o destaque é a diferença em % do normal. Uma correção única erraria em quase todo lugar, porque o desvio muda com a estação e com o ano.
2. **O normal da grade é a média de 1998 a 2025**, todos os anos completos. Não é a normal climatológica de 1991 a 2020, e todo número diz o período. Vale também para o mapa da primavera (#152), que previa 1998 a 2020.
3. **Para a gestão, a classe da chuva importa mais que o milímetro.** Quando a grade for usada em classes no dia, ela leva o aviso de que a chuva pode ter sido mais forte, e a estação, onde houver, é a referência. As classes serão revistas com o retorno de quem lê.

**Para que usar cada uma:** a grade, para comparar municípios e regiões com o normal e para lugares sem estação; a estação, para o total em mm num ponto, para temporais e para recordes.

**Limites:** o INMET alimenta o MERGE, e o arquivo não diz que pluviômetro foi usado, então a comparação não é uma validação independente. O acerto nos municípios sem estação não foi medido. A diferença mistura o erro da grade com a escala, porque a estação mede um ponto, e a grade, um quadrado de 10 km.

## Revisão (30/12/2026): os modelos da grade no BigQuery

Decidido com o PO na #150: **o dbt roda no GitHub Actions**, depois de cada coleta do MERGE, com o acesso sem chave que já existe. Rodar no computador do projeto permitiria testar antes do merge, mas exigiria instalar e autenticar o Google Cloud nele e lembrar de rodar todo dia.

- **Um projeto dbt, dois destinos.** No PostgreSQL rodam os modelos das estações; no BigQuery, os da grade. Cada destino liga só os seus, e o `dbt build` local não muda.
- **O mesmo SQL nos dois bancos.** Como o acesso ao Google Cloud só vale na `main`, cada PR testa os modelos da grade no PostgreSQL, com dados de exemplo. O que só aparece no BigQuery de verdade é visto depois do merge, e a falha vira issue.
- **Três tabelas**, nos quatro níveis (município, microrregião, macrorregião e estado): `grade_chuva_diaria_regiao`, `grade_climatologia_mensal_regiao` e `grade_anomalia_mensal_regiao`. O prefixo `grade_` evita misturá-las com as das estações, que têm outro dia, outra média e outro normal.
- **Uma fórmula só:** a média das células pela área coberta, em todos os níveis.
- **O grau de confiança vai junto.** `fracao_com_pluviometro` diz que parte do território teve pluviômetro usado pelo INPE no dia ou no mês.
- **O mês em curso não tem diferença**, só a chuva acumulada: comparar meio mês com o normal do mês inteiro pareceria seca. O mês fecha quando o último dia chega e faltam no máximo 10% dos dias.
- **Custo:** cada consulta que leria mais de 2 GB é recusada antes de rodar.
- **Conferência:** com os novembros de 1998 a 2026, os modelos deram os números do [notebook 06](../../notebooks/06-merge-contra-estacoes.ipynb): 163,4 mm no estado, 9,2 mm abaixo do normal, e 43 municípios abaixo da média.

**Do BigQuery ao contrato, por dados abertos.** Decidido com o PO na mesma data: depois dos testes, o workflow publica as três tabelas numa [release do GitHub](https://github.com/renanricardosilva/chuva-es/releases/tag/dados-grade), sempre no mesmo endereço, e o `etl/load_grid.py` as leva para o PostgreSQL.

- **Por quê:** o computador do projeto carrega sem senha nem Google Cloud, e qualquer pessoa pode usar os dados. A alternativa era ler direto da nuvem, com dados privados e uma autenticação a mais.
- **O erro vai ao lado do número**, na página da release e no `LEIA-ME.md` ([texto](../dados-abertos-grade.md)), com o crédito ao INPE e a licença CC BY-SA 4.0.
- **Só o que passou nos testes é publicado.** Se um teste falha, ficam no ar os arquivos do dia anterior, e uma issue é aberta.
- **O histórico não é guardado:** cada dia substitui o anterior. O que o INPE regravou fica registrado no manifesto da coleta.
- **Os números saem com 3 casas decimais.**

## Revisão (30/12/2026): dias com chuva

Ideia do PO na #167: o mesmo total pode cair em poucos dias ou se espalhar pelo mês. A tabela mensal ganha `dias_com_chuva`, `dias_com_chuva_normal` e `maior_chuva_dia_mm`. Coluna nova é compatível, e o contrato continua na versão 1.

- **Dia com chuva:** 1 mm ou mais, em média, sobre o município. É o limite dos índices ETCCDI, já usado na [ADR 0008](0008-analise-el-nino-la-nina.md).
- **Na região e no estado, a média dos municípios pela área.** A alternativa era contar os dias em que a média da região passou de 1 mm. Ela infla com o tamanho do território, porque sempre chove em algum canto: o estado teria 12,0 dias por mês, contra 8,7 na média dos municípios. Por isso o número da região pode ser quebrado, como 16,9.
- **Comparação com as estações:** nos mesmos dias, em 12 municípios com estação, a grade conta 8,7 dias por mês no município, e a estação, 8,4 (correlação mensal de 0,89, com diferença média de 1,6 dia). A contagem é boa; a grade continua amenizando a chuva forte, e por isso não há coluna de dias de temporal.
- **`maior_chuva_dia_mm` é a média do território**, e não o maior valor num ponto dele.
- **Novembro de 2026:** no estado, 16,9 dias com chuva, contra 13,8 do normal, com o total 5% abaixo da média. Em Vitória, 18 dias contra 12,1, com o total igual ao normal. Em 64 dos 78 municípios choveu em mais dias que o normal, e em 36 deles o total ficou abaixo.
