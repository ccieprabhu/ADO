#!/usr/bin/env bash
set -euo pipefail
if [[ -f ".env" ]]; then set -a; source .env; set +a; fi
: "${SOURCE_ORG:?}"; : "${TARGET_ORG:?}"; : "${SOURCE_FEED:?}"; : "${TARGET_FEED:?}"
echo "This script gives example commands to sync packages. Adjust per ecosystem."
echo "NuGet example:"
echo "  # dotnet nuget add source "$SOURCE_ORG/_packaging/$SOURCE_FEED/nuget/v3/index.json" -n src"
echo "  # dotnet nuget add source "$TARGET_ORG/_packaging/$TARGET_FEED/nuget/v3/index.json" -n dst"
echo "  # for each package/version: dotnet nuget push <nupkg> --source dst"
echo "npm example:"
echo "  # npm config set @scope:registry "$TARGET_ORG/_packaging/$TARGET_FEED/npm/registry/""
echo "Universal Packages example:"
echo "  # az artifacts universal download --organization $SOURCE_ORG --feed $SOURCE_FEED --name <pkg> --version <ver> --path ./tmp && az artifacts universal publish --organization $TARGET_ORG --feed $TARGET_FEED --name <pkg> --version <ver> --path ./tmp"
