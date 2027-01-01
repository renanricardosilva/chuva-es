# 0008 — Método da análise da chuva com o El Niño e a La Niña

- **Data:** 2026-12-14
- **Status:** aceita (método); revista em 2026-12-16 com as regras da chuva diária (#99); resultados registrados em 2026-12-18 (ver [Revisão](#revisão-18122026-resultados-da-análise))
- **Relação:** usa a série regional da [ADR 0006](0006-anomalias-regionais.md) e as convenções da [ADR 0004](0004-convencoes-de-agregacao.md); base das issues #97 (índice no banco), #98 (série sazonal), #99 (chuva diária e extremos), #100 (notebook) e #101 (resultados)

## Contexto

A pergunta do PO (11/12/2026) é se os ciclos de seca e de chuva intensa no ES acompanham os ciclos oficiais de El Niño e La Niña. O banco tem a chuva de 2006 a outubro de 2026, cerca de 20 estações chuvosas, com episódios marcantes: a crise hídrica de 2014 a 2016 (−28%, −40% e −25% no estado), a seca do Norte em 2023 (−41%) e o contraste regional de 2022.

A pergunta é atual. Em dezembro de 2026 está em curso um El Niño muito forte: o CPC/NOAA mantém o status de *El Niño Advisory* desde meados do ano, e a OMM registrou intensidade muito forte entre agosto e outubro de 2026. A análise desta ADR é **retrospectiva**: mostra o que aconteceu no ES nos episódios anteriores e não é uma previsão para o verão de 2026/27, que nem está no banco.

### Como o El Niño e a La Niña são medidos

- **ONI (Oceanic Niño Index):** a média móvel de 3 meses das anomalias de temperatura da superfície do mar na região Niño 3.4 (5°N–5°S, 120°–170°W). Um episódio de El Niño (La Niña) é um período em que o índice fica acima de +0,5 °C (abaixo de −0,5 °C) por pelo menos 5 trimestres móveis seguidos.
- **RONI (Relative Oceanic Niño Index):** desde 1º de fevereiro de 2026, é o índice **oficial** do CPC para o monitoramento e a previsão do ENSO (NWS, *Public Information Statement* 26-05). Parte das mesmas anomalias da região Niño 3.4, subtrai a anomalia média de toda a faixa tropical (20°N–20°S) e reescala o resultado para a amplitude do índice tradicional. O motivo: com o aquecimento do oceano tropical, a média de 30 anos usada pelo ONI fica defasada, e o RONI mede o que importa para a atmosfera, o contraste entre o Pacífico central e o resto dos trópicos. A mudança é **retroativa**: os episódios históricos são reclassificados pelo RONI.
- **Diferença na nossa série:** pelos valores de novembro a janeiro dos arquivos oficiais do CPC (ERSSTv6, obtidos em 14/12/2026 e carregados na #97), três verões mudam de fase entre os dois índices: 2016/17 (ONI −0,37, neutro; RONI −0,89, La Niña), 2019/20 (ONI 0,75, El Niño; RONI 0,22, neutro) e 2024/25 (ONI −0,43, neutro; RONI −1,05, La Niña). Na primeira versão desta ADR, os valores do RONI vinham da tabela da versão 5 dos dados (ERSSTv5); a conclusão não mudou.

### O que a literatura diz sobre o ES e o Sudeste

- **O sinal muda com a estação.** Na primavera, o principal modo de variabilidade da chuva na América do Sul é um dipolo entre o centro-leste e o sudeste do continente, ligado ao ENSO; no verão, o modo principal tem forma parecida, mas não é fortemente ligado ao ENSO, e a chuva de verão no centro-leste do Brasil tem relação inversa com a da primavera (Grimm e Zilli). Na La Niña, por exemplo, a primavera tem chuva acima do normal no centro-leste do Brasil, mas em dezembro e janeiro a estrutura térmica dessa região passa a desfavorecer a chuva (Grimm, 2004). Grimm (2003) discute o peso dos processos regionais e da influência remota do Pacífico no efeito do El Niño sobre a monção de verão no Brasil.
- **No ES, há tendência, mas não regra.** Um trabalho da UFES associa a La Niña ao deslocamento da Zona de Convergência do Atlântico Sul para o norte, com mais chuva e enchentes no ES. Em Linhares, 65% dos anos com chuva abaixo da média coincidiram com El Niño, e cerca de 40% dos anos acima da média, com La Niña (Salles et al., 2018). Outro trabalho da UFES analisou a crise hídrica de 2014 a 2016 à luz do ENSO (Bragança, 2024).
- **Leitura:** o Sudeste fica numa faixa de transição entre o Sul (mais chuva com El Niño) e o Norte e o Nordeste (seca com El Niño). Espera-se, no máximo, uma tendência de El Niño mais seco e La Niña mais chuvosa no ES, irregular e dependente da estação. "O ENSO explica pouco da chuva do ES" é um resultado possível e legítimo.

### Índices de extremos

O padrão internacional é o conjunto de índices do ETCCDI (Expert Team on Climate Change Detection and Indices), calculados a partir da chuva diária: a maior chuva em um dia (Rx1day), o número de dias com 20 mm ou mais (R20mm) ou com um limiar escolhido pelo usuário (Rnnmm), a maior sequência de dias com menos de 1 mm (CDD) e o total nos dias com chuva (PRCPTOT). Na implementação de referência (ClimDex), um mês com mais de 3 dias em falha e um ano com mais de 15 dias em falha ficam sem valor.

## Decisão

1. **Índice:** o **RONI** é o índice principal, por ser o oficial desde fevereiro de 2026 e valer também para o histórico. O **ONI** entra como teste de sensibilidade, porque toda a literatura anterior a 2026 usou o ONI. A versão de cada índice (base ERSST) e a data do download ficam registradas na #97. Se a conclusão mudar de um índice para o outro, isso é um achado e será dito.
2. **Fase de cada trimestre:** El Niño ou La Niña quando o trimestre faz parte de um episódio oficial (índice além de ±0,5 °C por pelo menos 5 trimestres móveis seguidos, como nas tabelas do CPC); neutro nos demais. O valor contínuo do índice também é guardado, para a correlação.
3. **Períodos de comparação:**
   - **Primavera** (outubro a dezembro), comparada com o índice de outubro a dezembro (OND) do mesmo ano;
   - **Verão** (janeiro a março), comparado com o índice de janeiro a março (JFM) do mesmo ano;
   - **Ano hidrológico** (outubro a setembro, rotulado como "2015/16"), para a visão dos ciclos de seca e de chuva ao longo da série, sem teste por fase.

   Um período só tem valor quando todos os seus meses têm valor na série regional.
4. **Unidades espaciais:** o estado e as 4 macrorregiões, com a série regional da ADR 0006 (anomalias por estação), para que a falha de uma estação não pareça seca.
5. **Variáveis analisadas:**
   - **Total do período**, como anomalia em relação à média dos mesmos meses (em %);
   - **Rx1day**, a maior chuva em um dia;
   - **R20mm**, dias com 20 mm ou mais (comparável com outros estudos);
   - **R50mm**, dias com 50 mm ou mais (limiar mais ligado a enchentes e deslizamentos);
   - **CDD**, a maior sequência de dias com menos de 1 mm.

   Os índices diários são calculados por estação, no dia civil do horário de Vitória (ADR 0004), e resumidos por região a partir das estações válidas no período, com o número de estações registrado. As regras de completude do dia e de dias em falha dentro de uma sequência seca são decididas e testadas na #99, partindo das regras do ClimDex.
6. **Estatística:**
   - comparação das fases pela distribuição (mediana, intervalo interquartil e cada estação chuvosa mostrada como um ponto), e não só pela média;
   - correlação de Spearman entre o índice e cada variável, por região e período;
   - teste de permutação (10.000 permutações) para a diferença de medianas entre El Niño e La Niña;
   - tamanho do efeito sempre ao lado do p-valor;
   - como serão dezenas de testes (regiões × períodos × variáveis), os p-valores são corrigidos por Benjamini-Hochberg, e a leitura procura padrões coerentes entre regiões e variáveis, e não um p < 0,05 isolado;
   - teste de robustez: repetir sem o episódio mais forte (2015/16), para ver se um único evento sustenta a conclusão.
7. **Linguagem dos resultados:** "associação", e não "causa"; "variabilidade", e não "tendência"; e a palavra "exploratório" sempre que a amostra for pequena.

## Alternativas consideradas

- **ONI como índice principal:** foi o oficial até janeiro de 2026 e é o da literatura, mas o CPC o substituiu porque a média de 30 anos que ele usa fica defasada com o aquecimento dos trópicos. Fica como teste de sensibilidade.
- **Ano civil:** corta a estação chuvosa ao meio e mistura, no mesmo ano, o fim de um episódio e o começo de outro.
- **Estação chuvosa inteira (outubro a março) num bloco só:** se o efeito se inverte entre a primavera e o verão, como sugere a literatura, os dois se cancelam, e a análise concluiria "não há efeito" por erro de método.
- **Só dezembro a fevereiro (DJF):** é o trimestre mais usado na literatura para o pico do ENSO, mas deixa de fora outubro e novembro, o início das chuvas, quando o sinal do ENSO na primavera é mais forte.
- **Correlação de Pearson, regressão linear e teste t:** supõem relação linear ou distribuição normal, e são sensíveis a um único ano extremo (2015/16) numa amostra de cerca de 20. Spearman e permutação fazem menos suposições.
- **SPI (Índice de Precipitação Padronizado):** é a referência para secas, mas exige ajustar uma distribuição a séries mais longas que as nossas. Fica como evolução.
- **Incluir outros modos de variabilidade** (temperatura do Atlântico Sul, Oscilação Madden-Julian, Modo Anular Sul): influenciam a chuva do ES, mas ampliam a análise além do que 20 anos sustentam. Ficam registrados como limite.

## Consequências

- O banco ganha uma tabela com os índices oficiais (#97) e views da série sazonal (#98) e da chuva diária com os índices de extremos (#99), que alimentam o notebook 03 (#100).
- Com cerca de 20 estações chuvosas e poucos episódios de cada fase, os resultados são exploratórios: mostram associações, sem poder estatístico para afirmar ausência de efeito.
- Um único episódio forte pode dominar o resultado; por isso o teste sem 2015/16.
- Os resultados não preveem o verão de 2026/27. Servem para dizer o que aconteceu no ES nos episódios anteriores e com que regularidade.
- Os índices do CPC podem ser revistos nos meses mais recentes (o filtro aplicado aos dados do oceano altera os últimos valores por até dois meses); a data do download fica registrada.
- **Revisão prevista:** com os resultados do notebook 03 (#101) e quando a série ganhar o verão de 2026/27.

## Revisão (16/12/2026): regras da chuva diária e dos índices de extremos (#99)

### O que mudou

A decisão 5 deixou para a #99 as regras da chuva diária. Antes de decidir, os dias foram medidos: dos 74.568 dias-estação da série, **85,3% têm todas as horas** com registro, 3,7% têm de 90% a 99%, 1,1% de 75% a 89%, 4,3% menos de 75% e 5,6% nenhuma hora. Até 2019, com o horário de verão, há 115 dias de 23 horas e 117 de 25 horas. Somar as 3,6 milhões de horas em dias leva cerca de 3 s.

### Decisão

1. **Dia válido:** todas as horas daquele dia com registro (23, 24 ou 25), e fora de um mês suspeito do controle de qualidade (ADR 0006). Estações automáticas costumam falhar justamente durante temporais (queda de energia, raio, sensor encharcado): as horas que faltam não são um sorteio, e um dia incompleto tenderia a subestimar a chuva forte.
2. **Dia em falha numa sequência seca:** encerra a sequência, como na implementação de referência (ClimDex). O CDD só pode sair menor do que o real, nunca inventar uma estiagem.
3. **Período válido** (regras do ClimDex): nenhum mês com mais de 3 dias em falha e, no ano hidrológico, no máximo 15 dias em falha no total.
4. **Meses suspeitos:** os seus dias contam como falha. Sem isso, o zero falso de Nova Venécia em março de 2021 viraria uma estiagem de 31 dias.
5. **Técnicas (decididas por Claude e registradas aqui):** a sequência seca é contada dentro do período, para que os períodos sejam comparáveis; a chuva diária é uma **view materializada**, atualizada pelo `etl/load_measurements.py` como a mensal (ADR 0007).

### Resultados (16/12/2026)

- **Amostra:** para o estado, os extremos têm 18 verões, 18 primaveras e 11 anos hidrológicos válidos, contra 20, 19 e 19 na série de anomalias. Vitória não tem nenhuma primavera válida depois de 2019.
- **Conferências:** o CDD da primavera de 2019 em Vitória (15 dias, de 8 a 22/12, encerrado por uma falha) bateu com a contagem à mão; o verão de 2021 de Nova Venécia saiu inválido; as consultas levam de 0,4 a 0,6 s.
- **Maior chuva diária da série:** 281,8 mm em Alfredo Chaves, em 30/11/2012. O valor é isolado no espaço (a segunda maior do estado naquele dia foi 77,6 mm), mas o perfil horário é de um temporal real, com dois pulsos (até 42,6 mm/h às 8h e 67 mm/h às 12h) ao longo de cerca de 16 horas, e não de um defeito de sensor. Fica mantido como plausível, sem confirmação externa.
- **Mimoso do Sul (22 e 23/03/2024):** a enchente aparece nas estações vizinhas (Presidente Kennedy, 146,6 mm e 81,4 mm em dois dias; Alegre, 144,6 mm e 51,2 mm; em Presidente Kennedy, em 23 e 24/03), mas fora do topo da série: o epicentro não tem estação do INMET, e a maior chuva em um dia divide um evento de dois dias.

### Alternativas consideradas

- **Dia válido com 90% das horas ou mais:** recuperaria 3,7% dos dias, mas arriscaria subestimar os extremos nos dias de temporal. Pode ser testado como sensibilidade no notebook 03.
- **Pular os dias em falha numa sequência seca:** inventaria estiagens quando o dia em falha foi chuvoso.
- **Calcular os índices sobre a chuva horária, sem materializar o dia:** cada consulta levaria cerca de 3 s a mais.

### Consequências

- A análise dos extremos tem amostra menor que a das anomalias, sobretudo no ano hidrológico.
- **Evolução prevista:** o Rx5day (maior acumulado em 5 dias), que capta melhor enchentes de vários dias, como a de Mimoso do Sul.

## Revisão (18/12/2026): resultados da análise

### O que mudou

O [notebook 03](../../notebooks/03-secas-chuvas-intensas-enso.ipynb) (#100) aplicou o método desta ADR à série de 2006 a 30/11/2026, executado em 17/12/2026 (RONI e ONI baixados em 14/12/2026). Pelo RONI, a amostra do estado tem 5 primaveras de El Niño, 11 de La Niña e 3 neutras, e 5 verões de El Niño, 10 de La Niña e 5 neutros.

### Resultados

| Achado | Números (cenário RONI) |
|---|---|
| Nenhum teste passa na correção de Benjamini-Hochberg | 0 de 50 Spearman e 0 de 50 diferenças de medianas com q < 0,05, nos três cenários; menor q = 0,17 |
| Sinal coerente de seca com El Niño | 45 de 50 correlações com o sinal "mais seco" (primavera 21 de 25, verão 24 de 25) |
| Estado, total | Spearman −0,30 na primavera e −0,40 no verão; mediana das primaveras de El Niño 44 pontos percentuais abaixo da das de La Niña |
| Peso de 2015/16 | sem o episódio, a diferença da primavera no estado cai de −44 para −22 pontos (p de 0,07 para 0,43) |
| Mais robustos (com o ONI e sem 2015/16) | CDD da primavera no Norte (ρ = 0,58); R50mm do verão na Central (ρ = −0,63); R20mm do verão no Norte (ρ = −0,50); total do verão na Central (ρ = −0,41) |
| Ciclos (ano hidrológico) | 2015/16 o mais seco (−47%), na sequência seca de 2014/15 a 2016/17 (−32% em média); sequência chuvosa de 2008/09 a 2011/12 (+20%) |

- **A inversão entre a primavera e o verão** descrita por Grimm para o centro-leste do Brasil não apareceu: as duas estações apontam para seca com El Niño. Isso não a descarta no ES; só diz que ela não aparece nestes 20 anos.
- **O ONI conta a mesma história**, com correlações parecidas ou um pouco mais fracas.
- A coerência entre regiões não é um teste à parte: as regiões compartilham os anos, e o estado é a média das macrorregiões.

### Decisão

1. **O resultado é comunicado como sinal de atenção, e não como previsão nem como causa:** em 20 anos, primaveras e verões com El Niño tenderam a ser mais secos no ES, com menos dias de chuva forte e veranicos mais longos; o padrão é coerente, mas estatisticamente frágil e em parte apoiado na seca de 2015/16.
2. **Na comunicação, a falta de significância é apresentada como falta de evidência, e não como ausência de efeito.**
3. **A análise é refeita** quando dezembro de 2026 e o RONI de OND de 2026 estiverem publicados, para incluir a primavera de 2026, em pleno El Niño muito forte.

### Alternativas consideradas

- **Apresentar só os resultados significativos:** não haveria nenhum, e o padrão coerente entre regiões e variáveis, que é a informação mais útil, ficaria de fora.
- **Apresentar os p-valores sem correção** (8 diferenças de medianas com p < 0,05): seria escolher os resultados depois de vê-los, com 50 testes por tipo.

### Consequências

- O README ganha a seção da análise, com o gráfico das primaveras e dos verões por fase.
- **Evolução prevista:** a primavera de 2026 com dezembro e o RONI de OND; o índice Rx5day (chuva acumulada em 5 dias, que captaria eventos como o de Mimoso do Sul em 2024); uma série mais longa, com estações convencionais ou pluviômetros de outras redes, para dar poder aos testes; e índices do Atlântico Sul, que também mexem com a chuva do ES.

## Revisão (26/12/2026): o Rx5day (#125)

### Decisão

O **Rx5day**, a maior chuva acumulada em 5 dias seguidos, entra na camada do dbt (`int_rx5day_periodo_estacao`), por estação e período, com a chuva diária que o alimenta (`int_chuva_diaria_estacao`, equivalente à `vw_chuva_diaria_estacao`).

1. **Dia válido e período válido:** as mesmas regras da revisão de 16/12/2026.
2. **Dia em falha dentro da janela:** conta como zero, como no código do *climdex.pcic*. O índice só pode sair menor do que o real, nunca maior; a coluna `rx5day_dias_em_falha` mostra quantos dias faltaram.
3. **Janela inteira dentro do período:** é o critério já usado na sequência seca, para que os períodos sejam comparáveis. Aqui há diferença em relação ao *climdex.pcic*, em que a janela pode cruzar a virada do período.

### Resultados

- **Conferência:** igual a um cálculo independente em Python num banco sintético (324 períodos, com dias em falha plantados), e o Rx1day e a validade iguais aos da `vw_extremos_periodo_estacao` nos 618 períodos do banco principal.
- **À mão:** Presidente Kennedy, 21 a 25/03/2024: 0 + 0 + 146,6 + 81,4 + 1,8 = **229,8 mm**. Alegre, 22 a 26/03/2024: 144,6 + 51,2 + 16,0 + 0,4 + 0,8 = **213,0 mm**. É a enchente de Mimoso do Sul: a chuva de Presidente Kennedy caiu em 23 e 24/03, e a maior chuva de um dia mostrava só 64% do evento.
- **Maior valor em período válido:** Vitória, 27 a 31/10/2009, **563,6 mm** (21,4 + 147,4 + 78,4 + 126,4 + 190,0). Conferido no arquivo do INMET: a chuva se espalha por muitas horas, sem passar de 34 mm em uma delas. A estação convencional de Vitória registrou 406,4 mm no mês; pela leitura dela, das 9h às 9h, a automática dá 457,6 mm, porque a chuva da noite de 31/10 passa para novembro. O evento é real, e a diferença que sobra é compatível com dois pluviômetros em pontos diferentes.
- **Temporal e chuva longa são coisas diferentes:** em Alfredo Chaves (30/11/2012), um único dia responde por 97% dos 5 dias; em Vitória (2009), por 34%.

### Cuidado: o índice não é uma lista de recordes

As chuvas de **dezembro de 2013** ficam fora do ranking dos anos hidrológicos, porque o ano 2013/14 é inválido nas duas estações. Em Vitória, dezembro está completo: os 22 dias em falha do ano são de abril a julho de 2014, meses depois do evento. Em Santa Teresa são 80 dias em falha: 62 entre maio e agosto de 2014, mas também 7 em novembro e 4 em dezembro de 2013 (dias 1 a 4, antes da chuva forte). Pelos arquivos do INMET, foram **464,0 mm em Santa Teresa** (20 a 24/12) e **378,4 mm em Vitória** (18 a 22/12).

A validade do período serve para **comparar anos** sem que as falhas pareçam seca. Para dizer **quais foram as maiores chuvas**, ela não é necessária: o que foi medido aconteceu, e uma falha só pode esconder mais chuva. Um produto que publique recordes, como o boletim, precisa de uma lista de eventos à parte. **Evolução prevista**, com a versão 2 do contrato (ADR 0009).

## Referências

- BRAGANÇA, C. G. J. F. N. *Análise da influência dos fenômenos El Niño e La Niña na ocorrência de eventos climáticos de seca e enchente*. Dissertação (Mestrado em Engenharia Ambiental) — Universidade Federal do Espírito Santo, Vitória, 2024. Disponível em: <https://dspace5.ufes.br/handle/10/17963>.
- CLIMATE PREDICTION CENTER (CPC/NOAA). *Oceanic Niño Index (ONI)*, ERSST v6. Disponível em: <https://www.cpc.ncep.noaa.gov/products/analysis_monitoring/enso/oni/v6/>. Acesso em: 14 dez. 2026.
- CLIMATE PREDICTION CENTER (CPC/NOAA). *Relative Oceanic Niño Index (RONI)*. Disponível em: <https://www.cpc.ncep.noaa.gov/products/analysis_monitoring/enso/roni/>. Acesso em: 14 dez. 2026.
- CLIMATE PREDICTION CENTER (CPC/NOAA). *CPC adopts Relative Oceanic Niño Index (RONI) for reliable, responsive monitoring and tracking of ENSO*. Fev. 2026. Disponível em: <https://www.cpc.ncep.noaa.gov/products/analysis_monitoring/enso/roni/announcement.php>.
- CLIMATE PREDICTION CENTER (CPC/NOAA). *ENSO Diagnostic Discussion*, 12 nov. 2026. Disponível em: <https://www.cpc.ncep.noaa.gov/products/analysis_monitoring/enso_advisory/ensodisc.shtml>.
- ETCCDI. *Definitions of the 27 core indices*. Disponível em: <https://etccdi.pacificclimate.org/list_27_indices.shtml>.
- GRIMM, A. M. The El Niño impact on the summer monsoon in Brazil: regional processes versus remote influences. *Journal of Climate*, v. 16, p. 263–280, 2003.
- GRIMM, A. M. How do La Niña events disturb the summer monsoon system in Brazil? *Climate Dynamics*, v. 22, p. 123–138, 2004. DOI: 10.1007/s00382-003-0368-7.
- GRIMM, A. M.; ZILLI, M. T. *Predictability of South American summer monsoon precipitation from previous conditions in spring*. 33rd Annual Climate Diagnostics and Prediction Workshop (CPC/NOAA). Disponível em: <https://cpc.ncep.noaa.gov/products/outreach/workshops/CDPW33/abstracts/agrimm-mzilli.shtml>.
- NATIONAL WEATHER SERVICE. *Public Information Statement 26-05: implementing a Relative Oceanic Niño Index effective February 1, 2026*. 13 jan. 2026. Disponível em: <https://weather.gov/media/notification/pdf_2026/pns26-05_Relative_ONI.pdf>.
- PCIC. *climdex.pcic* (implementação de referência dos índices do ETCCDI, regras de dias em falha). Disponível em: <https://rdrr.io/cran/climdex.pcic/src/R/climdex.r>.
- SALLES, R. A. et al. Interferência dos fenômenos El Niño e La Niña no regime pluviométrico anual de Linhares, Espírito Santo. *SEAGRO: Anais de Semana Acadêmica do Curso de Agronomia do CCAE/UFES*, v. 2, n. 1, 2018. Disponível em: <https://periodicos.ufes.br/seagro/article/view/20714>.
- UNIVERSIDADE FEDERAL DO ESPÍRITO SANTO. *Análise da influência do El Niño e La Niña na ocorrência de inundações no Estado do Espírito Santo*. Repositório institucional da UFES. Disponível em: <https://dspace4.ufes.br/items/4f3c8aee-55fe-4b4b-a973-0b880e9dff5d>.
- WORLD METEOROLOGICAL ORGANIZATION. *El Niño/La Niña Update*, nov. 2026. Disponível em: <https://wmo.int/sites/default/files/2026-12/Factsheet-ENSO-Update-November-2026_en.pdf>.

## Revisão (01/01/2027): a análise sem os zeros suspeitos

O notebook 03 foi rodado de novo depois que os [zeros suspeitos](0006-anomalias-regionais.md#revisão-31122026-zeros-suspeitos) passaram a contar como chuva ausente (#153). Os dados vão até a mesma data, 30/11/2026, e a decisão de comunicação continua igual.

| Medida | 18/12/2026 | 01/01/2027 |
|---|---|---|
| Estado, primavera: mediana de El Niño menos a de La Niña | −44 pontos | −44 pontos |
| Estado, verão: Spearman do total | −0,40 | −0,42 |
| Norte, verão: Spearman do total | −0,26 | −0,39 |
| Sul, primavera: Spearman da maior sequência seca (CDD) | 0,46 | 0,60 |
| Correlações com o sinal "mais seco" | 45 de 50 | 45 de 50 |
| Testes que passam na correção | 0 | 0 |

- **No estado, o sinal é praticamente o mesmo; em algumas regiões, ficou um pouco mais forte.** Nem tudo subiu: os dias de chuva forte na primavera do Sul ficaram um pouco mais fracos (de −0,45 para −0,44 em R20mm e de −0,24 para −0,17 em R50mm).
- **O CDD da primavera no Sul entra entre os resultados mais robustos:** 0,57 com o ONI e 0,55 sem 2015/16. A razão é conhecida: em novembro e dezembro de 2020, ano de La Niña, o pluviômetro de Alfredo Chaves parou e criou um veranico que não existiu.
- **Um recorde falso saiu:** a maior sequência seca da série era a de 2025/26, com 38 dias na média do estado. Ela vinha dos 62 dias de zero em São Mateus. Sem esse trecho, o ano não tem extremos válidos, e a amostra do estado cai de 11 para 10 anos hidrológicos.
