#!/usr/bin/env bash
# Prepara o projeto do Google Cloud para a chuva em grade (ADR 0010, issue #146).
#
# Onde rodar: no Cloud Shell do console, já com a sua conta. Não pede nem cria chave ou senha.
# Pode rodar de novo: o que já existe é mantido.
#
#   bash infra/gcp/configurar.sh
set -euo pipefail

PROJETO="chuva-es-lab"
REGIAO="us-central1"
BUCKET="${PROJETO}-dados"
DATASETS=(fontes staging intermediate marts)

CONTA="github-coleta"
CONTA_EMAIL="${CONTA}@${PROJETO}.iam.gserviceaccount.com"

# Números, e não nomes: um nome pode ser reaproveitado por outra pessoa, o número não.
REPOSITORIO_ID="1450769242"   # renanricardosilva/chuva-es
GRUPO="github"
PROVEDOR="chuva-es"

titulo() { printf '\n== %s\n' "$*"; }

# Uma conta recém-criada leva alguns segundos para ser reconhecida pelos outros serviços.
tentar() {
  local n
  for n in 1 2 3 4 5 6; do
    if "$@" > /dev/null 2> /tmp/erro_gcp.txt; then return 0; fi
    echo "   aguardando (tentativa ${n} de 6)..."
    sleep "${ESPERA:-10}"
  done
  cat /tmp/erro_gcp.txt >&2
  return 1
}

titulo "Projeto"
gcloud config set project "$PROJETO" --quiet
NUMERO="$(gcloud projects describe "$PROJETO" --format='value(projectNumber)')"
echo "   ${PROJETO}, número ${NUMERO}"

titulo "Serviços necessários"
gcloud services enable --project "$PROJETO" \
  storage.googleapis.com bigquery.googleapis.com \
  iam.googleapis.com iamcredentials.googleapis.com sts.googleapis.com \
  cloudresourcemanager.googleapis.com
echo "   ligados"

titulo "Armazenamento: gs://${BUCKET}"
if gcloud storage buckets describe "gs://${BUCKET}" > /dev/null 2>&1; then
  echo "   já existe"
else
  gcloud storage buckets create "gs://${BUCKET}" --project "$PROJETO" --location "$REGIAO" \
    --uniform-bucket-level-access --public-access-prevention
fi

titulo "Conjuntos de dados do BigQuery, em ${REGIAO}"
for ds in "${DATASETS[@]}"; do
  if bq --project_id="$PROJETO" show --dataset "${PROJETO}:${ds}" > /dev/null 2>&1; then
    echo "   ${ds}: já existe"
  else
    bq --project_id="$PROJETO" --location="$REGIAO" mk --dataset "${PROJETO}:${ds}"
  fi
done

titulo "Conta de serviço do GitHub Actions, sem chave"
if gcloud iam service-accounts describe "$CONTA_EMAIL" --project "$PROJETO" > /dev/null 2>&1; then
  echo "   já existe"
else
  gcloud iam service-accounts create "$CONTA" --project "$PROJETO" \
    --display-name "Coleta pelo GitHub Actions"
fi

titulo "Permissões mínimas"
tentar gcloud storage buckets add-iam-policy-binding "gs://${BUCKET}" \
  --member "serviceAccount:${CONTA_EMAIL}" --role roles/storage.objectUser
echo "   objetos deste bucket: ler e gravar"
tentar gcloud projects add-iam-policy-binding "$PROJETO" \
  --member "serviceAccount:${CONTA_EMAIL}" --role roles/bigquery.jobUser --condition None
echo "   BigQuery: executar consultas"
for ds in "${DATASETS[@]}"; do
  tentar bq --project_id="$PROJETO" --location="$REGIAO" query --quiet --use_legacy_sql=false \
    "GRANT \`roles/bigquery.dataEditor\` ON SCHEMA \`${PROJETO}.${ds}\` TO 'serviceAccount:${CONTA_EMAIL}'"
  echo "   BigQuery: ler e gravar em ${ds}"
done

titulo "Confiança no GitHub (federação de identidade)"
if gcloud iam workload-identity-pools describe "$GRUPO" --project "$PROJETO" --location global > /dev/null 2>&1; then
  echo "   grupo: já existe"
else
  gcloud iam workload-identity-pools create "$GRUPO" --project "$PROJETO" --location global \
    --display-name "GitHub Actions"
fi

# Só este repositório, e só o branch main, conseguem entrar.
CONDICAO="assertion.repository_id == '${REPOSITORIO_ID}' && assertion.ref == 'refs/heads/main'"
ACAO="create-oidc"
if gcloud iam workload-identity-pools providers describe "$PROVEDOR" --project "$PROJETO" \
     --location global --workload-identity-pool "$GRUPO" > /dev/null 2>&1; then
  ACAO="update-oidc"
fi
gcloud iam workload-identity-pools providers "$ACAO" "$PROVEDOR" --project "$PROJETO" \
  --location global --workload-identity-pool "$GRUPO" \
  --issuer-uri "https://token.actions.githubusercontent.com" \
  --attribute-mapping "google.subject=assertion.sub,attribute.repository_id=assertion.repository_id,attribute.ref=assertion.ref" \
  --attribute-condition "$CONDICAO"

tentar gcloud iam service-accounts add-iam-policy-binding "$CONTA_EMAIL" --project "$PROJETO" \
  --role roles/iam.workloadIdentityUser \
  --member "principalSet://iam.googleapis.com/projects/${NUMERO}/locations/global/workloadIdentityPools/${GRUPO}/attribute.repository_id/${REPOSITORIO_ID}"
echo "   o repositório pode usar a conta ${CONTA}"

titulo "Conferência"
echo "   chaves criadas para a conta (esperado: 0):"
gcloud iam service-accounts keys list --iam-account "$CONTA_EMAIL" --project "$PROJETO" \
  --managed-by user --format 'value(name)' | wc -l
gcloud storage buckets describe "gs://${BUCKET}" \
  --format 'value(location,uniform_bucket_level_access,public_access_prevention)'
bq --project_id="$PROJETO" ls --datasets "${PROJETO}:"

titulo "Pronto. Copie as duas linhas abaixo para a conversa (não são segredo)"
echo "PROJETO_NUMERO=${NUMERO}"
echo "PROVEDOR=projects/${NUMERO}/locations/global/workloadIdentityPools/${GRUPO}/providers/${PROVEDOR}"
