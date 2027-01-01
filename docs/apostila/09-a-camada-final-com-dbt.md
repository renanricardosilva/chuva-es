# 9. A camada final: dbt, testes e catálogo

Este capítulo entrou na Sprint 8 e continua o capítulo 3. Lá, as regras moravam em views escritas à mão. Aqui, elas viram **modelos** do dbt, com testes, dicionário e um contrato com quem usa os dados ([ADR 0009](../decisoes/0009-dbt-e-contrato-da-camada-final.md)).

## O problema

Até a Sprint 7, o banco tinha um só consumidor principal, o painel. Com o boletim automatizado e outros projetos chegando, três perguntas ficaram sem resposta:

1. **O que posso ler?** Um produto que lê qualquer view quebra quando ela muda.
2. **O dado de hoje está bom?** A conferência era manual, num script que alguém tinha de lembrar de rodar.
3. **De onde vem este número?** A resposta estava espalhada pelos arquivos SQL.

## O que é o dbt

O **dbt** (*data build tool*) transforma dados **dentro do banco**. Cada modelo é um arquivo com um `SELECT`; o dbt descobre a ordem, cria as tabelas e views e roda os testes. Ele não carrega dados: isso continua com o Python.

| Termo | O que é | No projeto |
|---|---|---|
| **Fonte** (*source*) | tabela que o dbt lê, mas não cria | as 11 tabelas criadas pelos scripts SQL e pelo ETL |
| **Modelo** (*model*) | um `SELECT` que vira view ou tabela | 24 |
| **Seed** | CSV pequeno, versionado, que vira tabela | os valores extremos já conferidos |
| **Teste** | consulta que procura linhas erradas; achar alguma é falhar | 84 |
| **Exposure** | declaração de quem usa os dados | o painel e o notebook do climograma |

São os números do PostgreSQL, na Sprint 9. Os modelos da chuva em grade usam o mesmo projeto e rodam na nuvem (capítulo 10).

O `ref('modelo')` no lugar do nome da tabela é o que dá ao dbt o mapa das dependências, e com ele a ordem de execução e a **linhagem**.

## Três camadas

| Camada | Papel | Comparação |
|---|---|---|
| `staging` | arruma nomes e tipos, uma view por fonte | a mercadoria conferida na chegada |
| `intermediate` | aplica as regras: completude, climatologia, anomalia, controle de qualidade | a cozinha |
| `marts` | **o contrato**: tabelas prontas, com forma estável | a prateleira |

Só a prateleira é para o cliente. O usuário `boletim` do banco, por exemplo, lê `marts` e mais nada.

### Contrato

O **contrato** é a promessa de que nome, grão, colunas e significado não mudam sem aviso. Coluna ou tabela nova é compatível; tirar, renomear ou mudar o sentido exige versão nova. A versão 1 nasceu com 5 tabelas e ganhou a sexta, a do climograma, sem mudar de versão.

## Migrar sem mudar o número

Reescrever uma regra que funciona é arriscado. A saída foi a **paridade**: as views antigas e os modelos novos conviveram, e um script (`sql/paridade_dbt.sql`) comparou os dois conteúdos nos dois sentidos, com a soma e a maior diferença. Só depois de 0 diferenças o painel mudou de endereço.

## Testes: dado errado que não passa despercebido

- **Estrutura:** chave única, grão, valor que tem de existir, relação entre tabelas.
- **Faixa plausível:** nenhuma hora com chuva negativa, nenhum mês com temperatura média acima de 35 °C.
- **Regra de negócio:** a média do estado é a média das 4 macrorregiões; a média das razões de cada estação é 1.

### Erro ou aviso

**Erro** é o impossível: interrompe. **Aviso** é o improvável: pede uma conferência. As chuvas de dezembro de 2013 em Santa Teresa (837,8 mm no mês) dispararam um aviso e eram reais. Depois da conferência, o valor entra na lista de `valores_conferidos`, com a conclusão, e o aviso não se repete. Se uma carga mudar o valor, ele volta.

### Onde o teste fica importa

Um erro plantado de 2.000 mm em uma hora mostrou um defeito no desenho: os testes sobre `marts` rodam **depois** de a tabela ser refeita. Eles acusavam o erro com o dado ruim já na prateleira. As verificações que barram foram para a `intermediate`, onde uma falha impede a tabela final de ser refeita.

A regra para qualquer produto automático: **só ler o contrato depois de um `dbt build` sem erro**.

### Banco vazio testa o código; banco com dados testa os dados

O GitHub constrói tudo num banco vazio a cada mudança. Isso prova que o código funciona, e não que o dado está bom. O verde do GitHub e o verde do banco principal respondem a perguntas diferentes.

## Catálogo e linhagem

O [catálogo](https://renanricardosilva.github.io/chuva-es/) é o dicionário publicado de cada tabela e coluna, com fonte, unidade e atualização, e a **linhagem**: o caminho de cada número, do arquivo do INMET ao painel. Ele é gerado do próprio código a cada mudança, e por isso não envelhece como um documento à parte.

## O registro das cargas

A tabela `manifesto_ingestao` guarda uma linha por arquivo carregado: o **hash** (a impressão digital do conteúdo), as linhas novas e as **alteradas**. É como o projeto fica sabendo que o INMET corrigiu um valor antigo. O histórico legível está no [CHANGELOG dos dados](../dados/CHANGELOG.md).

O teste com um arquivo real achou outro defeito: na volta do horário de verão, uma hora se repete, e o Python a tratava como nova. A comparação passou a ser feita em UTC, a mesma lição do capítulo 2.

## A rotina de cada mês

**Carga → `dbt build` → atualizar o painel.** As tabelas de `marts` não se atualizam sozinhas. Quem pula o passo do meio vê o dado antigo, **sem nenhum erro**, e por isso a carga termina com um aviso quando algo mudou.

## Isso é DataOps?

São práticas de **DataOps**: transformação versionada, testes automáticos, integração contínua, linhagem e registro de cargas. Faltavam duas para fechar o ciclo: a carga agendada e o aviso de falha. A chuva em grade já tem as duas desde a Sprint 9 (capítulo 10). A das estações continua manual, porque o INMET bloqueia scripts.

> **Para fixar.** A carga de dezembro rodou, mas ninguém rodou o `dbt build`. O que o painel mostra depois de atualizado?
>
> *Resposta:* os dados até novembro, sem erro nenhum. O painel lê `marts`, que só muda com o `dbt build`. É um erro silencioso, o tipo mais perigoso: parece certo.
