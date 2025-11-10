#!/usr/bin/env bash
set -euo pipefail
CFG="config/orgs.json"
OUT=".env"
if [[ ! -f "$CFG" ]]; then echo "Missing $CFG"; exit 1; fi
SOURCE_ORG=$(jq -r '.source_org' $CFG)
TARGET_ORG=$(jq -r '.target_org' $CFG)
SRC_PROJ=$(jq -r '.projects[0].source_project' $CFG)
DST_PROJ=$(jq -r '.projects[0].target_project' $CFG)
SRC_FEED=$(jq -r '.feeds.source_feed' $CFG)
DST_FEED=$(jq -r '.feeds.target_feed' $CFG)
PAT_VAL="${AZDO_PAT:-REPLACE_WITH_PAT}"

cat > "$OUT" <<ENV
AZDO_PAT=$PAT_VAL
SOURCE_ORG=$SOURCE_ORG
TARGET_ORG=$TARGET_ORG
SOURCE_PROJECT=$SRC_PROJ
TARGET_PROJECT=$DST_PROJ
SOURCE_FEED=$SRC_FEED
TARGET_FEED=$DST_FEED
ENV
echo "Wrote $OUT from $CFG (PAT kept as provided or placeholder)."
