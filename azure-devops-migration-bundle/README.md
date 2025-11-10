# Azure DevOps Org-to-Org Migration Bundle

This package helps you migrate **everything** practical from one Azure DevOps Organization to another:
- Git Repos, Wikis
- Boards (Work Items + History + Links + Attachments)
- YAML & Classic Pipelines (export + guidance for import)
- Variable Groups / Library
- Artifacts Feeds (npm/nuget/universal) – re-publish/sync
- Test Plans & Suites (export/import via REST)
- Service Connections (manual template to recreate)
- Permissions mapping guidance
- Validation scripts and a migration tracker

## Quick Start
1. Copy `.env.example` to `.env` and fill in your values.
2. Install prerequisites:
   - Bash: `jq`, `curl`, `git`
   - PowerShell: PowerShell 7+, `Microsoft.PowerShell.SecretManagement` (optional), `Microsoft.Graph` (optional)
3. Run scripts from `scripts/bash` or `scripts/powershell`. Each script has `--help`.
4. Use `config/migration.json` with the Azure DevOps Migration Tools for **Boards**.
5. Run validation scripts in `validation/` after each migration phase.

> Note: Some Classic pipeline details and Service Connections must be recreated due to secrets and IDs not exportable by API.

## Order of Operations (Recommended)
1. Freeze source to read-only window (communicate change freeze).
2. `migrate-repos` (and wikis).
3. Migrate **Boards** using Azure DevOps Migration Tools (see `config/migration.json`).
4. Export/import **Variable Groups**.
5. Export **Classic Pipelines** JSON (import is guided).
6. Reconnect **YAML Pipelines** (service connections, variables, agent pools).
7. Migrate **Artifacts** (re-publish).
8. Migrate **Test Plans/Suites/Cases** using provided scripts.
9. Run validation and cut over.
10. Archive source org (optional) and decommission.

## References
- Azure DevOps REST API: https://learn.microsoft.com/rest/api/azure/devops
- Migration Tools: https://github.com/nkdAgility/azure-devops-migration-tools
