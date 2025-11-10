#!/usr/bin/env bash
set -euo pipefail
if [[ -f ".env" ]]; then set -a; source .env; set +a; fi
: "${AZDO_PAT:?Missing AZDO_PAT}"
: "${SOURCE_ORG:?Missing SOURCE_ORG}"

curl -sS -u :$AZDO_PAT "$SOURCE_ORG/_apis/distributedtask/variablegroups?api-version=7.0"  | jq '.' > export.variablegroups.json
echo "Saved variable groups to export.variablegroups.json"
