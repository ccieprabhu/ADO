#!/usr/bin/env bash
set -euo pipefail
# Migrates code-based wiki (repo: <project>.wiki)
if [[ -f ".env" ]]; then set -a; source .env; set +a; fi
: "${AZDO_PAT:?Missing AZDO_PAT}"
: "${SOURCE_ORG:?Missing SOURCE_ORG}"
: "${TARGET_ORG:?Missing TARGET_ORG}"
: "${SOURCE_PROJECT:?Missing SOURCE_PROJECT}"
: "${TARGET_PROJECT:?Missing TARGET_PROJECT}"

set +x
git clone --mirror "$SOURCE_ORG/$SOURCE_PROJECT/_git/$SOURCE_PROJECT.wiki"
pushd "$SOURCE_PROJECT.wiki.git" >/dev/null
git push --mirror "$TARGET_ORG/$TARGET_PROJECT/_git/$TARGET_PROJECT.wiki"
popd >/dev/null
rm -rf "$SOURCE_PROJECT.wiki.git"
echo "Wiki migrated."
