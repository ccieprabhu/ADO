param([string]$ConfigPath = ".\config\orgs.json",[string]$OutPath = ".\.env")
$ErrorActionPreference = 'Stop'
if (!(Test-Path $ConfigPath)) { throw "Missing $ConfigPath" }
$json = Get-Content $ConfigPath -Raw | ConvertFrom-Json
$pat = if ($env:AZDO_PAT) { $env:AZDO_PAT } else { "REPLACE_WITH_PAT" }
$lines = @()
$lines += "AZDO_PAT=$pat"
$lines += "SOURCE_ORG=$($json.source_org)"
$lines += "TARGET_ORG=$($json.target_org)"
$lines += "SOURCE_PROJECT=$($json.projects[0].source_project)"
$lines += "TARGET_PROJECT=$($json.projects[0].target_project)"
$lines += "SOURCE_FEED=$($json.feeds.source_feed)"
$lines += "TARGET_FEED=$($json.feeds.target_feed)"
$lines -join "`n" | Set-Content $OutPath
Write-Host "Wrote $OutPath from $ConfigPath"
