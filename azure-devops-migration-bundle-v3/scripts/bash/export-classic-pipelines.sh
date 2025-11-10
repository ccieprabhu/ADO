#!/usr/bin/env bash
set -euo pipefail
if [[ -f ".env" ]]; then set -a; source .env; set +a; fi
: "${AZDO_PAT:?Missing AZDO_PAT}"
: "${SOURCE_ORG:?Missing SOURCE_ORG}"
: "${SOURCE_PROJECT:?Missing SOURCE_PROJECT}"

curl -sS -u :$AZDO_PAT "$SOURCE_ORG/$SOURCE_PROJECT/_apis/build/definitions?api-version=7.0" | jq '.' > export.build-definitions.json
curl -sS -u :$AZDO_PAT "$SOURCE_ORG/$SOURCE_PROJECT/_apis/release/definitions?api-version=7.0" | jq '.' > export.release-definitions.json || echo "Release API may require preview or permissions."
echo "Exported classic pipelines JSON. Import requires mapping IDs; see README."
