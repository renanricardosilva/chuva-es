# Chuva em grade por município do Espírito Santo: dados abertos

Quanto choveu em cada dia e em cada mês, desde 1998, nos 78 municípios, nas microrregiões, nas macrorregiões e no estado. Atualizado todo dia pelo projeto [chuva-es](https://github.com/renanricardosilva/chuva-es), sem hora garantida, em geral com a chuva até a véspera.

## Leia antes de usar

- **É uma estimativa, e não uma medição no município.** Os valores vêm do MERGE, do CPTEC/INPE, que combina satélite e pluviômetros numa grade de 10 km.
- **Ela marca menos chuva que as estações:** cerca de 20% a menos em média, nas 13 estações do INMET no estado, de 2006 a 2026. A chuva forte é amenizada, e pode ter sido mais forte do que o número mostra.
- **O uso mais seguro é a comparação com o normal.** A grade concorda com as estações sobre o mês ter ficado acima ou abaixo da média em 88% dos meses. Para o total num ponto ou para um recorde, use uma estação.
- **Olhe o total e os dias com chuva juntos.** Um mês pode ter pouca chuva no total e chover em muitos dias, ou o contrário.
- **Onde `fracao_com_pluviometro` é baixa, confie menos:** o valor veio quase todo do satélite.
- **O dia vai das 10h da véspera às 9h da data**, no horário de Vitória. Não é o dia civil.
- **Os números podem mudar:** o INPE regrava dias antigos.
- **Não é alerta nem previsão.** Para avisos, siga a Defesa Civil, o Incaper e o INMET.

A comparação com as estações está no [notebook 06](https://github.com/renanricardosilva/chuva-es/blob/main/notebooks/06-merge-contra-estacoes.ipynb), e as regras, na [ADR 0010](https://github.com/renanricardosilva/chuva-es/blob/main/docs/decisoes/0010-chuva-em-grade-e-previsao.md).

## Arquivos

| Arquivo | Uma linha por |
|---|---|
| `grade_chuva_diaria_regiao.zip` | território e dia (um CSV compactado, com quase 1 milhão de linhas) |
| `grade_anomalia_mensal_regiao.csv` | território e mês, com a diferença do normal |
| `grade_climatologia_mensal_regiao.csv` | território e mês do calendário: o normal, média de 1998 a 2025 |

CSV em UTF-8, com vírgula entre as colunas e ponto nos decimais. **Filtre sempre por um `nivel`**: `município`, `microrregião`, `macrorregião` ou `estado`.

| Coluna | O que é |
|---|---|
| `data`, `mes` | dia do MERGE; mês, representado pelo dia 1 |
| `nivel`, `regiao`, `id_municipio` | território e código do IBGE (só nos municípios) |
| `chuva_mm` | chuva média sobre o território, em mm |
| `climatologia_mm`, `chuva_media_mm` | normal do mês, em mm |
| `desvio_padrao_mm` | quanto o mês costuma variar de um ano para outro, em mm |
| `anomalia_mm`, `razao` | chuva menos o normal; chuva dividida pelo normal. Vazias no mês em curso |
| `dias_com_chuva` | dias com 1 mm ou mais. Nas regiões e no estado, média dos municípios pela área |
| `dias_com_chuva_normal`, `dias_com_chuva_medio` | normal de dias com chuva no mês, média de 1998 a 2025 |
| `maior_chuva_dia_mm` | chuva do dia mais chuvoso, na média do território, em mm |
| `n_dias`, `dias_do_mes`, `mes_fechado` | dias com dados, dias do mês e se o mês já terminou |
| `fracao_com_pluviometro` | parte da área com pluviômetro usado pelo INPE, de 0 a 1 |

## Licença e crédito

[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.pt-br). Ao usar, cite:

> Chuva: MERGE, CPTEC/INPE (Rozante et al., 2010), recortada e agregada para o ES pelo projeto chuva-es.

**O que foi alterado:** a grade original foi recortada para o ES, e as células, convertidas em médias por território, com o peso da área.

Rozante, J. R.; Moreira, D. S.; de Goncalves, L. G. G.; Vila, D. A. (2010). Combining TRMM and surface observations of precipitation: technique and validation over South America. *Weather and Forecasting*, 25(3), 885–894. [doi:10.1175/2010WAF2222325.1](https://doi.org/10.1175/2010WAF2222325.1)
