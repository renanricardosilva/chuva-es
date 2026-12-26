{% docs __overview__ %}
# Catálogo de dados do chuva-es

Dicionário e linhagem do banco ambiental do Espírito Santo: o que é cada tabela, de onde veio cada dado, quais testes ele passou e quem é o responsável.

O projeto está no [GitHub](https://github.com/renanricardosilva/chuva-es). As decisões por trás das regras estão nas [ADRs](https://github.com/renanricardosilva/chuva-es/tree/main/docs/decisoes).

## Por onde começar

**Quer usar os dados?** Leia só o esquema `marts`, no menu à esquerda (Projects → chuva_es → models → marts). É o contrato: 6 tabelas com forma estável.

| Tabela | Responde a |
|---|---|
| `estacoes` | onde se mede |
| `chuva_mensal_estacao` | quanto choveu em cada mês, em cada estação, e se dá para confiar |
| `climatologia_mensal_regiao` | quanto costuma chover em cada mês, por região |
| `climograma_mensal_regiao` | quanto chove e quanto faz de calor em cada mês, por região, e quais meses são secos |
| `anomalia_mensal_estacao` | quanto cada mês fugiu do normal, por estação |
| `anomalia_mensal_regiao` | quanto cada mês e cada ano fugiram do normal, por região e no estado |

**Quer saber de onde um número veio?** Abra a tabela e clique no botão verde do canto inferior direito para ver a **linhagem**.

## As camadas

1. **Fontes** (`public`): as tabelas carregadas dos arquivos do INMET, do IBGE e do CPC/NOAA. Cada arquivo carregado fica registrado em `manifesto_ingestao`.
2. **`staging`**: as fontes com nomes e tipos arrumados, sem regra de negócio.
3. **`intermediate`**: as etapas das regras, como completude, climatologia, anomalia e controle de qualidade.
4. **`marts`**: o contrato, o que os produtos leem.

## Antes de usar

- A rede é pequena: 13 estações do INMET na série, 11 delas com dados de 2026, e há microrregiões sem nenhuma.
- A climatologia usa os anos disponíveis de cada estação (de 2006 em diante, mínimo de 5), e não a normal oficial de 30 anos.
- O painel do Power BI lê o contrato e aparece na linhagem, em Exposures. Os mapas do QGIS ainda leem as views antigas (`vw_*`), que dão os mesmos resultados e ficam fora deste catálogo.
- Este catálogo descreve a estrutura do banco. Os dados em si não estão aqui.
{% enddocs %}
