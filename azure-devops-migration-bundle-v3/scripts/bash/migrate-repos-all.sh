#!/usr/bin/env bash
set -euo pipefail
# Requires: jq, git, curl
CFG="config/orgs.json"
if [[ ! -f "$CFG" ]]; then echo "Missing $CFG"; exit 1; fi

# Load .env if present
if [[ -f ".env" ]]; then set -a; source .env; set +a; fi
: "${AZDO_PAT:?Missing AZDO_PAT}"
SOURCE_ORG=$(jq -r '.source_org' $CFG)
TARGET_ORG=$(jq -r '.target_org' $CFG)

auth() { printf ":%s" "$AZDO_PAT" | base64; }
api() { curl -sS -H "Authorization: Basic $(auth)" -H "Content-Type: application/json" "$@"; }

jq -c '.projects[]' $CFG | while read -r row; do
  SRC_PROJ=$(jq -r '.source_project' <<<"$row")
  DST_PROJ=$(jq -r '.target_project' <<<"$row")
  echo "=== Migrating repos for $SRC_PROJ -> $DST_PROJ ==="
  REPOS=$(api "$SOURCE_ORG/$SRC_PROJ/_apis/git/repositories?api-version=7.0" | jq -r '.value[].name')
  for REPO in $REPOS; do
    echo "[Repo] $REPO"
    git clone --mirror "$SOURCE_ORG/$SRC_PROJ/_git/$REPO"
    pushd "$REPO.git" >/dev/null
    EXISTS=$(api "$TARGET_ORG/$DST_PROJ/_apis/git/repositories/$REPO?api-version=7.0" | jq -r '.name // empty' || true)
    if [[ -z "$EXISTS" ]]; then
      echo "Creating repo $REPO in target..."
      api -X POST --data "{\"name\":\"$REPO\"}" "$TARGET_ORG/$DST_PROJ/_apis/git/repositories?api-version=7.0" >/dev/null
    fi
    git push --mirror "$TARGET_ORG/$DST_PROJ/_git/$REPO"
    popd >/dev/null
    rm -rf "$REPO.git"
  done
done
echo "All project repos migrated."
