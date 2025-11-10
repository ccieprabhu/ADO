#!/usr/bin/env bash
set -euo pipefail
if [[ -f ".env" ]]; then set -a; source .env; set +a; fi
: "${AZDO_PAT:?}"; : "${SOURCE_ORG:?}"; : "${TARGET_ORG:?}"; : "${SOURCE_PROJECT:?}"; : "${TARGET_PROJECT:?}"
auth=$(printf ":%s" "$AZDO_PAT" | base64)
h=("-H" "Authorization: Basic $auth")
reposS=$(curl -sS "${h[@]}" "$SOURCE_ORG/$SOURCE_PROJECT/_apis/git/repositories?api-version=7.0" | jq '.value|length')
reposT=$(curl -sS "${h[@]}" "$TARGET_ORG/$TARGET_PROJECT/_apis/git/repositories?api-version=7.0" | jq '.value|length')
echo "Repos Source=$reposS Target=$reposT"
