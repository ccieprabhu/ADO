#!/usr/bin/env bash
set -euo pipefail
if [[ -f ".env" ]]; then set -a; source .env; set +a; fi
: "${AZDO_PAT:?Missing AZDO_PAT}"
: "${TARGET_ORG:?Missing TARGET_ORG}"

: "${1:?Usage: import-variable-groups.sh <file.json>}"
curl -sS -u :$AZDO_PAT -X POST -H "Content-Type: application/json"  --data @"$1" "$TARGET_ORG/_apis/distributedtask/variablegroups?api-version=7.0" | jq '.'
