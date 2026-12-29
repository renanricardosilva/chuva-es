#!/usr/bin/env bash
# Avisa de uma falha na coleta: abre uma issue para o responsável ou, se já houver uma aberta, comenta nela.
# Uso: avisar_falha.sh "nome da coleta"   (precisa de GH_TOKEN com permissão para issues)
set -euo pipefail
titulo="fix(coleta): falha em $1"
texto="A execução de $(date -u '+%d/%m/%Y %H:%M') UTC falhou: ${GITHUB_SERVER_URL}/${GITHUB_REPOSITORY}/actions/runs/${GITHUB_RUN_ID}

A próxima execução tenta de novo o que faltou. Se esta issue receber mais comentários, é porque a falha continua."
numero="$(gh issue list --repo "$GITHUB_REPOSITORY" --state open --limit 200 --json number,title \
  --jq "[.[] | select(.title == \"${titulo}\")][0].number // empty")"
if [ -n "$numero" ]; then
  gh issue comment "$numero" --repo "$GITHUB_REPOSITORY" --body "$texto"
else
  gh issue create --repo "$GITHUB_REPOSITORY" --title "$titulo" --body "$texto" \
    --label bug --assignee "$GITHUB_REPOSITORY_OWNER"
fi
