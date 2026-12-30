# Prontidão do banco para o boletim

O que o banco já entrega a um produto automatizado, o que falta e o que o boletim precisa dele (#122). O boletim é um projeto à parte, que começa pela #135: aqui ficam só o checklist do banco e a especificação mínima da seção de chuva.

## 1. Checklist de prontidão (25/12/2026)

| Item | Situação | Onde |
|---|---|---|
| Contrato: 6 tabelas com forma estável | pronto | [ADR 0009](decisoes/0009-dbt-e-contrato-da-camada-final.md) |
| Chuva diária por município e região, em grade (30/12/2026) | pronto: 3 tabelas `grade_*`, com `python -m etl.load_grid` | [ADR 0010](decisoes/0010-chuva-em-grade-e-previsao.md) |
| Testes automáticos, que barram o dado errado antes do contrato | pronto | #119 |
| Catálogo com dicionário e linhagem | pronto | [catálogo](https://renanricardosilva.github.io/chuva-es/) |
| Registro de cada carga | pronto | [CHANGELOG dos dados](dados/CHANGELOG.md) |
| Usuário somente leitura, restrito ao contrato | pronto | `sql/07_usuario_leitura.sql` |
| Carga dos dados do INMET | manual: o portal exige download por uma pessoa | [ADR 0002](decisoes/0002-acesso-aos-dados.md) |
| Banco acessível de fora do computador do PO | falta: PostgreSQL no Azure | ADR 0009, revisão de 25/12 |
| Extremos, dias sem chuva e El Niño no contrato | falta: versão 2 do contrato | ADR 0009 |
| Qualidade do ar, poeira e desmatamento no contrato | falta: decidir no projeto do boletim | |

**Regra de uso:** ler o contrato só depois de um `dbt build` que terminou sem erro. Num relatório mensal, basta encadear: carga → `dbt build` → relatório, e parar se um passo falhar.

**A nuvem não é pré-requisito da primeira edição.** Como o relatório é mensal e a carga já depende de uma pessoa, ele pode ser gerado no mesmo computador, logo depois da carga. A nuvem passa a ser necessária quando o envio precisar acontecer sozinho.

## 2. Especificação mínima do boletim: seção de chuva

### Decidido pelo PO (25/12/2026)

- **Leitor principal:** o subsecretário e o secretário da Seama.
- **Outros leitores:** imprensa, outros órgãos (como o CICC) e a sociedade.
- **Formato:** relatório automatizado, com a síntese dos dados do mês.
- **Envio:** por e-mail. A visão é uma edição semanal, na segunda de manhã.
- **Frequência agora:** mensal para a chuva. Só a qualidade do ar poderia ser semanal hoje.

| Pergunta | Indicador | Tabela do contrato |
|---|---|---|
| Quanto choveu em cada região? | chuva do mês, em mm, por macrorregião e no estado | `anomalia_mensal_regiao` |
| Foi mais ou menos que o esperado? | esperado em mm e desvio em % | `anomalia_mensal_regiao` |
| E no ano, como estamos? | acumulado do ano contra o esperado | `anomalia_mensal_regiao` |
| A rede funcionou? | % de horas com registro de chuva por estação e classe do mês | `chuva_mensal_estacao` + `estacoes` |
| Quanto falhou, e onde? | % de falhas no estado, por região e por estação, com o município | `chuva_mensal_estacao` + `estacoes` |

As cinco perguntas são respondidas hoje, só com o contrato e com o usuário `boletim`.

**Conclusão no topo:** poucas frases geradas dos números, porque é o que os gestores leem primeiro. Exemplo com os dados de novembro de 2026:

> Novembro de 2026: choveu 15% acima do esperado no Espírito Santo, mas o Norte ficou 32% abaixo. No ano, o estado acumula 18% a mais que o normal até novembro. Atenção: 4 das 11 estações do INMET não tiveram dados suficientes, e as regiões Central e Norte dependem de uma estação cada.

**Duas edições do mesmo dado:** a interna, para os gestores, e a pública, enviada depois, só com o que pode ser divulgado.

**Falhas por região e por estação:** a falha é a parte das horas do mês sem registro de chuva.

```sql
SELECT coalesce(e.nome_macrorregiao, 'Espírito Santo') AS regiao,
       coalesce(e.nome_estacao, '(total)') AS estacao,
       CASE WHEN grouping(e.nome_estacao) = 0 THEN max(e.nome_municipio) END AS municipio,
       round(100 - 100.0 * sum(c.horas_com_registro) / sum(c.horas_do_mes)) AS falhas_pct
FROM marts.chuva_mensal_estacao AS c
JOIN marts.estacoes AS e USING (id_estacao)
WHERE c.mes = '2026-11-01'
GROUP BY ROLLUP (e.nome_macrorregiao, e.nome_estacao)
ORDER BY e.nome_macrorregiao NULLS FIRST, grouping(e.nome_estacao) DESC, falhas_pct DESC;
```

### Cuidados

- **Mês excluído não vira chuva publicada.** Uma estação com menos de 75% das horas tem total subestimado: no relatório, mostrar "dado insuficiente", e não os mm.
- **O percentual de horas é do pluviômetro**, e não da estação inteira: ela pode registrar temperatura e não registrar chuva.
- **Região com 1 ou 2 estações** precisa dizer isso ao lado do número.
- **Data de referência visível** em toda edição.
- **O contrato diz quanto e onde falhou, mas não em que dias:** ele é mensal. Os dias entram com a versão 2 do contrato.
- **O nome da estação nem sempre é o do município:** a SANTA TERESA fica em Santa Leopoldina. Mostrar os dois.

## 3. O que o banco pode responder: hoje e no futuro

| Tema | Hoje | Atualização possível | O que falta |
|---|---|---|---|
| Chuva | mês e ano por região, esperado, operação da rede | mensal, por volta do dia 5 do mês seguinte (informação do PO, a confirmar com dezembro) | outra fonte para ser semanal: a chuva em grade do INPE, em construção na Sprint 9 ([ADR 0010](decisoes/0010-chuva-em-grade-e-previsao.md)) |
| Qualidade do ar | dados validados até out/2026 e índice horário preliminar desde 11/12/2026 (ar-saude-es) | semanal, com dado preliminar | camada final própria e aviso de dado preliminar |
| Poeira sedimentável | rede manual até set/2026 (ar-saude-es) | mensal, com atraso de cerca de 3 meses | camada final própria |
| Desmatamento | não está neste banco: fica em arquivos do projeto de florestas | conforme as cargas da SCCON e do Idaf | entrar no banco e seguir as regras de divulgação |
| Temperatura | média de cada mês por região (`climograma_mensal_regiao`) | mensal | quanto cada mês fugiu do normal; investigar os valores fora do padrão (#142) |
| Queimadas e clima | ideias para a fase seguinte | a definir | fontes e projeto |

**O ponto máximo:** cruzar os temas por município e semana, por exemplo seca, calor, queimadas e qualidade do ar no mesmo quadro. O que permite isso é todos usarem os mesmos municípios, regiões e calendário, que este banco já tem.
