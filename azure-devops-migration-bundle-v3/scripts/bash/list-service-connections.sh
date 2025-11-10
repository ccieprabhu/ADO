#!/usr/bin/env bash
set -euo pipefail
if [[ -f ".env" ]]; then set -a; source .env; set +a; fi
: "${AZDO_PAT:?Missing AZDO_PAT}"
: "${SOURCE_ORG:?Missing SOURCE_ORG}"
: "${SOURCE_PROJECT:?Missing SOURCE_PROJECT}"

curl -sS -u :$AZDO_PAT "$SOURCE_ORG/$SOURCE_PROJECT/_apis/serviceendpoint/endpoints?api-version=7.0" | jq '.value[] | {name, type, id, url: .url, authorization: .authorization.parameters | {authenticationType, tenantid, serviceprincipalid, username}}'
