#!/usr/bin/env bash
set -euo pipefail
# verify-repo-hashes.sh — Full integrity (remote refs + local object store) with auto-clean
# Requires: git, curl, jq, sha1sum
# Usage: ./validation/verify-repo-hashes.sh [--config config/orgs.json] [--report repo-integrity-report.txt]

CFG="config/orgs.json"
REPORT="validation/repo-integrity-report-20251109-184401.txt"
DETAILS="validation/repo-integrity-details.json"

for arg in "$@"; do
  case "$arg" in
    --config=*) CFG="${arg#*=}";;
    --report=*) REPORT="${arg#*=}";;
    --details=*) DETAILS="${arg#*=}";;
    --help) echo "Usage: $0 [--config config/orgs.json] [--report file] [--details file]"; exit 0;;
  esac
done

# Load .env if present
if [[ -f ".env" ]]; then set -a; source .env; set +a; fi
: "${AZDO_PAT:?Missing AZDO_PAT}"

if [[ ! -f "$CFG" ]]; then echo "Missing $CFG"; exit 1; fi

auth_b64() { printf ":%s" "$AZDO_PAT" | base64; }
api() { curl -sS -H "Authorization: Basic $(auth_b64)" -H "Content-Type: application/json" "$@"; }

SRC_ORG=$(jq -r '.source_org' "$CFG")
TGT_ORG=$(jq -r '.target_org' "$CFG")

mkdir -p "$(dirname "$REPORT")"
: > "$REPORT"

details_tmp=$(mktemp)
echo '{"results":[],"summary":{}}' > "$details_tmp"

total=0; passed=0; failed=0

while IFS= read -r row; do
  SRC_PROJ=$(jq -r '.source_project' <<<"$row")
  TGT_PROJ=$(jq -r '.target_project' <<<"$row")
  repos=$(api "$SRC_ORG/$SRC_PROJ/_apis/git/repositories?api-version=7.0" | jq -r '.value[].name')
  for REPO in $repos; do
    ((total++))
    echo "=== Repo: $SRC_PROJ/$REPO ===" | tee -a "$REPORT"

    SRC_URL="$SRC_ORG/$SRC_PROJ/_git/$REPO"
    TGT_URL="$TGT_ORG/$TGT_PROJ/_git/$REPO"
    # Embed PAT for ls-remote / clone operations
    SRC_URL_AUTH="${SRC_URL/https:\/\//https://:$AZDO_PAT@}"
    TGT_URL_AUTH="${TGT_URL/https:\/\//https://:$AZDO_PAT@}"

    # --- Remote refs comparison ---
    SRC_REFS=$(git ls-remote "$SRC_URL_AUTH" | sort)
    TGT_REFS=$(git ls-remote "$TGT_URL_AUTH" | sort || true)
    mismatch_remote=0
    if ! diff -u <(echo "$SRC_REFS") <(echo "$TGT_REFS") >/dev/null; then
      mismatch_remote=1
      echo "✖ Remote refs mismatch" | tee -a "$REPORT"
    else
      echo "✔ Remote refs match ($(echo "$SRC_REFS" | wc -l) refs)" | tee -a "$REPORT"
    fi

    # --- Local deep integrity (mirror clone + fsck + object hash) ---
    TMPDIR=$(mktemp -d)
    SRC_DIR="$TMPDIR/source.git"
    TGT_DIR="$TMPDIR/target.git"
    git clone --mirror "$SRC_URL_AUTH" "$SRC_DIR" >/dev/null 2>&1
    git clone --mirror "$TGT_URL_AUTH" "$TGT_DIR" >/dev/null 2>&1 || true

    fsck_src=$(git -C "$SRC_DIR" fsck --full 2>&1 || true)
    fsck_tgt=$(git -C "$TGT_DIR" fsck --full 2>&1 || true)
    if [[ -n "$fsck_src" && "$fsck_src" != *"dangling"* && "$fsck_src" != *"notice: No default references"* ]]; then
      echo "✖ Source fsck warnings/errors: $fsck_src" | tee -a "$REPORT"
    fi
    if [[ -n "$fsck_tgt" && "$fsck_tgt" != *"dangling"* && "$fsck_tgt" != *"notice: No default references"* ]]; then
      echo "✖ Target fsck warnings/errors: $fsck_tgt" | tee -a "$REPORT"
    fi

    hash_dir() { find "$1/objects" -type f -print0 | xargs -0 sha1sum 2>/dev/null | sort | sha1sum | awk '{print $1}'; }
    SRC_HASH=$(hash_dir "$SRC_DIR" || echo "NA")
    TGT_HASH=$(hash_dir "$TGT_DIR" || echo "NA")

    mismatch_local=0
    if [[ "$SRC_HASH" != "$TGT_HASH" ]]; then
      mismatch_local=1
      echo "✖ Local object store hash differs (src=$SRC_HASH tgt=$TGT_HASH)" | tee -a "$REPORT"
    else
      echo "✔ Local object store hash identical (sha1=$SRC_HASH)" | tee -a "$REPORT"
    fi

    if [[ $mismatch_remote -eq 0 && $mismatch_local -eq 0 ]]; then
      ((passed++))
      echo "Repo integrity: PASS" | tee -a "$REPORT"
      status="PASS"
    else
      ((failed++))
      echo "Repo integrity: FAIL" | tee -a "$REPORT"
      status="FAIL"
    fi
    echo >> "$REPORT"

    # Append to details JSON using python for simplicity
    python3 - "$details_tmp" "$SRC_PROJ" "$REPO" "$SRC_HASH" "$TGT_HASH" "$status" "$mismatch_remote" "$mismatch_local" <<'PY'
import json,sys
p, proj, repo, sh, th, status, mrem, mloc = sys.argv[1:]
with open(p) as f: d=json.load(f)
d["results"].append({
  "project": proj,
  "repo": repo,
  "remote_match": (mrem=="0"),
  "source_hash": sh,
  "target_hash": th,
  "local_match": (mloc=="0"),
  "status": status
})
with open(p,"w") as f: json.dump(d,f,indent=2)
PY

    # Auto-clean temp clones
    rm -rf "$TMPDIR"
  done
done < <(jq -c '.projects[]' "$CFG")

# Write summary to report
{
  echo "SUMMARY"
  echo "--------"
  echo "Repos scanned: $total"
  echo "Passed: $passed"
  echo "Failed: $failed"
  echo "Report saved: $REPORT"
} | tee -a "$REPORT"

# Save details JSON (append summary)
python3 - "$details_tmp" "$total" "$passed" "$failed" "$DETAILS" <<'PY'
import json,sys
p, total, passed, failed, outp = sys.argv[1:]
with open(p) as f: d=json.load(f)
d["summary"] = {"scanned": int(total), "passed": int(passed), "failed": int(failed)}
with open(outp,"w") as f: json.dump(d,f,indent=2)
PY
rm -f "$details_tmp"
echo "Details JSON: $DETAILS"
