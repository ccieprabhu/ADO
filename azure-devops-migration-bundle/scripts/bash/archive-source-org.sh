#!/usr/bin/env bash
set -euo pipefail
# Creates a JSON snapshot list of projects, repos, pipelines, service connections for audit
if [[ -f ".env" ]]; then set -a; source .env; set +a; fi
: "${AZDO_PAT:?}"; : "${SOURCE_ORG:?}"; : "${SOURCE_PROJECT:?}"

ts=$(date +%Y%m%d-%H%M%S)
mkdir -p archive-$ts
curl -sS -u :$AZDO_PAT "$SOURCE_ORG/_apis/projects?api-version=7.0" > archive-$ts/projects.json
curl -sS -u :$AZDO_PAT "$SOURCE_ORG/$SOURCE_PROJECT/_apis/git/repositories?api-version=7.0" > archive-$ts/repos.json
curl -sS -u :$AZDO_PAT "$SOURCE_ORG/$SOURCE_PROJECT/_apis/build/definitions?api-version=7.0" > archive-$ts/build-defs.json
curl -sS -u :$AZDO_PAT "$SOURCE_ORG/$SOURCE_PROJECT/_apis/serviceendpoint/endpoints?api-version=7.0" > archive-$ts/service-endpoints.json
echo "Archive saved to archive-$ts"
