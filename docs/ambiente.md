# Ambiente de desenvolvimento

Como recriar o ambiente do projeto do zero, no Windows.

## Banco de dados

- **PostgreSQL 18.1** (Windows x64), instalado pelo instalador oficial da EDB ([postgresql.org/download/windows](https://www.postgresql.org/download/windows/)). Roda como serviço do Windows (`postgresql-x64-18`), na porta 5432.
- **PostGIS 3.6.2**, instalado pelo Stack Builder (Spatial Extensions → *PostGIS 3.6 Bundle for PostgreSQL 18*). A versão 3.6.2 foi preferida à 3.7.0 por estabilidade: a 3.7 ainda estava na primeira publicação (.0).
- No instalador do PostGIS, a opção *Create spatial database* fica desmarcada: o banco é criado manualmente, com o nome do projeto.

### Criar o banco

```
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -d postgres -c "CREATE DATABASE ambiental_es;"
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -d ambiental_es -c "CREATE EXTENSION postgis;"
```

Verificação: `SELECT postgis_full_version();` no banco `ambiental_es` deve retornar a versão do PostGIS. O banco usa a codificação UTF8.

**Atenção à codificação no Windows:** o `psql` usa, por padrão, a codificação do terminal (WIN1252), e não a dos arquivos do projeto (UTF-8). Por isso, os scripts SQL começam com `SET client_encoding = 'UTF8';`; sem essa linha, os acentos são gravados corrompidos. Os acentos podem continuar aparecendo errados na **tela** do terminal, mas o dado gravado está correto.

**Saídas longas no `psql`:** o `psql` pagina os resultados longos e espera uma tecla para continuar. Para receber a saída inteira de uma vez, use a opção `-P pager=off`.

**`psql` no PATH:** nesta instalação, a pasta do `psql` não está no PATH do Windows; por isso, os comandos acima usam o caminho completo. Para digitar só `psql`:

- **na sessão atual** do PowerShell (vale até fechar o terminal):

  ```
  $env:Path += ";C:\Program Files\PostgreSQL\18\bin"
  ```

- **de forma permanente**, para o usuário (vale nos programas abertos depois do comando; no VS Code, é preciso fechar e reabrir o editor, porque o terminal integrado herda o PATH de quando o VS Code foi aberto):

  ```
  [Environment]::SetEnvironmentVariable("Path", [Environment]::GetEnvironmentVariable("Path", "User") + ";C:\Program Files\PostgreSQL\18\bin", "User")
  ```

  Teste num terminal novo: `psql --version` deve mostrar a versão (testado em 29/11/2026: `psql (PostgreSQL) 18.1`). O mesmo pode ser feito pela interface: *Configurações → Sistema → Sobre → Configurações avançadas do sistema → Variáveis de Ambiente*, no `Path` do usuário.

## Python

1. Criar e ativar o ambiente virtual (`.venv`) e instalar as dependências: `pip install -r requirements.txt`.
2. Copiar `.env.example` para `.env` e preencher a senha do banco. O `.env` não é versionado.
3. Testar a conexão, a partir da raiz do projeto: `python -m etl.check_connection`.

## Power BI

- **Power BI Desktop 2.159.1231.0** (64 bits, outubro de 2026).
- O painel está salvo como **Power BI Project** (`powerbi/chuva-es.pbip`): o relatório e o modelo ficam em arquivos de texto, que o Git consegue comparar. O modelo usa o formato TMDL (`powerbi/chuva-es.SemanticModel/definition/`).
- A opção **Data/hora automática** está desligada (*Opções → Arquivo atual → Carregamento de dados*), para o modelo não criar tabelas de calendário ocultas.

### Abrir o projeto e atualizar os dados

1. Ter o banco `ambiental_es` criado e carregado, com as views de `sql/04_views.sql`.
2. Abrir `powerbi/chuva-es.pbip` no Power BI Desktop.
3. Na primeira vez, o Power BI pede as credenciais do PostgreSQL (servidor `localhost`, banco `ambiental_es`): tipo de autenticação **Básico**, usuário `postgres` e a senha do banco. Desmarcar **"Usar a conexão criptografada"**, porque o PostgreSQL local não tem SSL configurado. A senha fica guardada no perfil do Windows, e não nos arquivos do projeto.
4. **Página Inicial → Atualizar** carrega os dados atuais do banco.

### O que não é versionado

O `.gitignore` exclui `powerbi/**/.pbi/cache.abf` (cópia local dos dados importados) e `powerbi/**/.pbi/localSettings.json` (configurações da máquina). Os dados vêm sempre do banco, na atualização.

## QGIS

- **QGIS 3.44.12** (Solothurn).
- O projeto está salvo como `qgis/chuva-es.qgs`, em XML (texto), que o Git consegue comparar; o formato padrão `.qgz` é um zip. O arquivo `qgis/chuva-es_attachments.zip`, criado ao lado, faz parte do projeto: guarda o banco de estilos do projeto (`styles.db`) e é versionado junto.
- As posições dos rótulos movidos à mão (ferramenta *Mover rótulo*) ficam no **armazenamento auxiliar**, `qgis/chuva-es.qgd`, um arquivo SQLite ligado às camadas pela chave de cada view (`id_microrregiao`). Ele também é versionado; sem ele, os rótulos voltam às posições automáticas. A cópia de segurança `qgis/chuva-es.qgs~`, que o QGIS grava a cada salvamento, fica fora do Git.
- As camadas são as views de `sql/05_views_espaciais.sql`. Como view não tem chave primária declarada, o **ID da feição** é escolhido ao adicionar a camada (Ctrl+L → PostgreSQL): `id_macrorregiao`, `id_microrregiao` e `id_estacao`.
- O SRC do projeto é **SIRGAS 2000 / UTM zona 24S (EPSG:31984)**, em metros. Os dados ficam em EPSG:4674 (graus) no banco, e o QGIS reprojeta na hora de desenhar.

### Conexão com o banco, sem senha no projeto

O projeto guarda só o nome de um serviço (`service='chuva_es'`). O endereço do banco e a senha ficam em dois arquivos no perfil do Windows, fora do repositório. O `psql` lê os mesmos arquivos e, com eles, para de pedir a senha.

1. Criar a pasta:

   ```
   New-Item -ItemType Directory -Force "$env:APPDATA\postgresql"
   ```

2. Criar `%APPDATA%\postgresql\pgpass.conf` com uma linha, no formato `servidor:porta:banco:usuário:senha`:

   ```
   localhost:5432:ambiental_es:postgres:SUA_SENHA
   ```

3. Criar `%APPDATA%\postgresql\pg_service.conf`:

   ```
   [chuva_es]
   host=localhost
   port=5432
   dbname=ambiental_es
   user=postgres
   ```

4. Indicar ao Windows onde está o arquivo de serviços (vale para os programas abertos depois; no VS Code, é preciso fechar e reabrir o editor):

   ```
   [Environment]::SetEnvironmentVariable("PGSERVICEFILE", "$env:APPDATA\postgresql\pg_service.conf", "User")
   ```

5. Testar num terminal novo: `psql "service=chuva_es" -c "SELECT count(*) FROM vw_estacao_mapa;"` deve mostrar 13 sem pedir senha (testado em 07/12/2026).
6. No QGIS: **Navegador → PostgreSQL → Nova conexão**, com **Nome** e **Serviço** `chuva_es`, **Host, Porta e Banco de dados em branco** e **Sem autenticação**.

O `.qgs` registra quem salvou e quando (`saveUser`, `saveUserFull`, `saveDateTime`); não são credenciais.

## Google Cloud

O projeto `chuva-es-lab` guarda e processa a chuva em grade ([ADR 0010](decisoes/0010-chuva-em-grade-e-previsao.md)). Nenhum produto lê de lá: o painel e o boletim leem só o contrato no PostgreSQL.

| Item | Nome | Observação |
|---|---|---|
| Região | `us-central1` | a faixa gratuita do Cloud Storage só vale em três regiões dos EUA, e os dados são públicos |
| Armazenamento | `gs://chuva-es-lab-dados` | privado, com o acesso público bloqueado |
| BigQuery | `fontes`, `staging`, `intermediate`, `marts` | as três últimas repetem as camadas do dbt |
| Conta do GitHub Actions | `github-coleta` | sem chave; lê e grava só no bucket e nos quatro conjuntos |

### Recriar do zero

1. **Criar o projeto** no [console](https://console.cloud.google.com/projectcreate), numa conta pessoal, e vinculá-lo à conta de faturamento do teste gratuito.
2. **Criar o orçamento** em *Faturamento → Orçamentos e limites*: somente alertas, mensal, R$ 20, só este projeto, com **todos os créditos desmarcados** (marcados, eles zeram o custo, e o aviso nunca chega). Avisos em 50%, 90% e 100%. O orçamento avisa, mas não bloqueia.
3. **Limitar o BigQuery**, que o orçamento não bloqueia. Em 28/12/2026, a cota diária *Query usage per day* (200 TiB) aparecia como não ajustável no projeto em teste gratuito. Enquanto durar o teste, a proteção é não fazer o upgrade, porque sem ele não há cobrança, e o teto por consulta (`maximum_bytes_billed`), que entra com o dbt (#150). **Se houver upgrade, reduzir a cota antes de tudo**, em *IAM e administrador → Cotas e limites do sistema*, para 30.720 MiB (30 GiB) por dia, o que cabe na faixa gratuita do mês.
4. **Rodar o script** no Cloud Shell, com o projeto selecionado. Ele pode ser repetido: o que já existe é mantido.

   ```
   bash infra/gcp/configurar.sh
   ```

5. **Conferir o acesso** pelo workflow [Acesso à nuvem](../.github/workflows/acesso-nuvem.yml), que também testa o que tem de falhar.

### Como o GitHub entra sem senha

A cada execução, o GitHub emite um documento de identidade que diz qual é o repositório e o branch. O Google confere esse documento e devolve um acesso que vale por pouco tempo. Só são aceitos este repositório, identificado pelo número, e o branch `main`. Não há chave para vazar, e um PR não consegue entrar.

### O dbt no BigQuery

O destino `bigquery` do `dbt/profiles.yml` é usado só pelo GitHub Actions (`modelos-nuvem.yml`), com os pacotes do `requirements-dbt-nuvem.txt`. O teto de 2 GB por consulta (`maximum_bytes_billed`) está no próprio perfil. Para recalcular fora de hora, use o botão **Run workflow**, em Actions → Modelos da chuva em grade.

### O prazo do teste

O teste gratuito termina por volta de **26/02/2027**. Sem o upgrade, o Google para os recursos e, depois de 30 dias, os apaga. A nuvem é reavaliada antes disso, na primeira semana de fevereiro ([ADR 0009](decisoes/0009-dbt-e-contrato-da-camada-final.md#revisão-25122026-a-nuvem-de-cada-uso)).

## Melhorias futuras

- Criar um usuário próprio do projeto, com permissões limitadas, em vez de usar o usuário administrador `postgres`.
