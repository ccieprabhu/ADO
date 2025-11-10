#!/usr/bin/env bash
set -euo pipefail
usage(){ cat <<USAGE
Migrate all Git repos from a Source Azure DevOps Project to a Target Project.
Requires: git, curl, jq
Reads env from .env (AZDO_PAT, SOURCE_ORG, TARGET_ORG, SOURCE_PROJECT, TARGET_PROJECT)

USAGE
}
if [[ "${1:-}" == "--help" ]]; then usage; exit 0; fi

# Load .env if present
if [[ -f ".env" ]]; then set -a; source .env; set +a; fi

: "${AZDO_PAT:?Missing AZDO_PAT}"
: "${SOURCE_ORG:?Missing SOURCE_ORG}"
: "${TARGET_ORG:?Missing TARGET_ORG}"
: "${SOURCE_PROJECT:?Missing SOURCE_PROJECT}"
: "${TARGET_PROJECT:?Missing TARGET_PROJECT}"

api() { curl -sS -u :$AZDO_PAT -H "Content-Type: application/json" "$@"; }

echo "Fetching repos from $SOURCE_ORG/$SOURCE_PROJECT ..."
REPOS=$(api "$SOURCE_ORG/$SOURCE_PROJECT/_apis/git/repositories?api-version=7.0" | jq -r '.value[].name')

for REPO in $REPOS; do
  echo "==> Migrating $REPO"
  git clone --mirror "$SOURCE_ORG/$SOURCE_PROJECT/_git/$REPO"
  pushd "$REPO.git" >/dev/null
  # Ensure target repo exists
  EXISTS=$(api "$TARGET_ORG/$TARGET_PROJECT/_apis/git/repositories/$REPO?api-version=7.0" | jq -r '.name // empty' || true)
  if [[ -z "$EXISTS" ]]; then
    echo "Creating repo $REPO in target..."
    api -X POST --data "{"name":"$REPO"}" "$TARGET_ORG/$TARGET_PROJECT/_apis/git/repositories?api-version=7.0" >/dev/null
  fi
  git push --mirror "$TARGET_ORG/$TARGET_PROJECT/_git/$REPO"
  popd >/dev/null
  rm -rf "$REPO.git"
done
echo "Done."
