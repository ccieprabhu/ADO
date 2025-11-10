param(
  [Parameter(Mandatory=$false)][string]$EnvFile = ".\.env",
  [Parameter(Mandatory=$false)][string]$SourceOrg,
  [Parameter(Mandatory=$false)][string]$TargetOrg,
  [Parameter(Mandatory=$false)][string]$SourceProject,
  [Parameter(Mandatory=$false)][string]$TargetProject,
  [Parameter(Mandatory=$false)][string]$Pat
)
$ErrorActionPreference = 'Stop'

if (Test-Path $EnvFile) {
  Get-Content $EnvFile | ForEach-Object {
    if ($_ -match "^\s*#") { return }
    if ($_ -match "^\s*$") { return }
    $k,$v = $_ -split "=",2
    if ($k -and $v) { setx $k $v > $null; $env:$k = $v }
  }
}
$Pat = $Pat ?? $env:AZDO_PAT
$SourceOrg = $SourceOrg ?? $env:SOURCE_ORG
$TargetOrg = $TargetOrg ?? $env:TARGET_ORG
$SourceProject = $SourceProject ?? $env:SOURCE_PROJECT
$TargetProject = $TargetProject ?? $env:TARGET_PROJECT

if (!$Pat -or !$SourceOrg -or !$TargetOrg -or !$SourceProject -or !$TargetProject) {
  throw "Missing required inputs. Ensure PAT/Org/Project values are set or .env is present."
}

$pair = ":" + $Pat
$B64 = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($pair))
$Headers = @{ Authorization = "Basic $B64" }

Write-Host "Fetching repos from $SourceOrg/$SourceProject"
$reposResp = Invoke-RestMethod -Headers $Headers -Uri "$SourceOrg/$SourceProject/_apis/git/repositories?api-version=7.0"
$repos = $reposResp.value.name

foreach ($repo in $repos) {
  Write-Host "==> Migrating $repo" -ForegroundColor Cyan

  git clone --mirror "$SourceOrg/$SourceProject/_git/$repo"
  Push-Location "$repo.git"
  try {
    $exists = $null
    try {
      $exists = Invoke-RestMethod -Headers $Headers -Uri "$TargetOrg/$TargetProject/_apis/git/repositories/$repo?api-version=7.0"
    } catch {}
    if (-not $exists) {
      Write-Host "Creating repo $repo in target..."
      $body = @{ name = $repo } | ConvertTo-Json
      Invoke-RestMethod -Headers $Headers -Method Post -Uri "$TargetOrg/$TargetProject/_apis/git/repositories?api-version=7.0" -Body $body -ContentType "application/json" | Out-Null
    }
    git push --mirror "$TargetOrg/$TargetProject/_git/$repo"
  } finally {
    Pop-Location
    Remove-Item -Recurse -Force "$repo.git"
  }
}
Write-Host "Done."
