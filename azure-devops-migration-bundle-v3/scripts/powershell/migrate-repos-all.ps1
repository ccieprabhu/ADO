param(
  [string]$ConfigPath = ".\config\orgs.json",
  [string]$EnvFile = ".\.env"
)
$ErrorActionPreference = 'Stop'
if (Test-Path $EnvFile) {
  Get-Content $EnvFile | ForEach-Object {
    if ($_ -match "^\s*#") { return }
    if ($_ -match "^\s*$") { return }
    $k,$v = $_ -split "=",2
    if ($k -and $v) { $env:$k = $v }
  }
}
if (!(Test-Path $ConfigPath)) { throw "Missing $ConfigPath" }
$json = Get-Content $ConfigPath -Raw | ConvertFrom-Json
$Pat = $env:AZDO_PAT
if (!$Pat) { throw "AZDO_PAT not set. Set in .env or env." }
$B64 = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":" + $Pat))
$Headers = @{ Authorization = "Basic $B64" }

foreach ($p in $json.projects) {
  $srcProj = $p.source_project
  $dstProj = $p.target_project
  Write-Host "=== Migrating repos for $srcProj -> $dstProj ===" -ForegroundColor Cyan
  $repos = (Invoke-RestMethod -Headers $Headers -Uri "$($json.source_org)/$srcProj/_apis/git/repositories?api-version=7.0").value.name
  foreach ($repo in $repos) {
    Write-Host "[Repo] $repo"
    git clone --mirror "$($json.source_org)/$srcProj/_git/$repo"
    Push-Location "$repo.git"
    try {
      $exists = $null
      try { $exists = Invoke-RestMethod -Headers $Headers -Uri "$($json.target_org)/$dstProj/_apis/git/repositories/$repo?api-version=7.0" } catch {}
      if (-not $exists) {
        Invoke-RestMethod -Headers $Headers -Method Post -Uri "$($json.target_org)/$dstProj/_apis/git/repositories?api-version=7.0" -Body (@{name=$repo} | ConvertTo-Json) -ContentType "application/json" | Out-Null
      }
      git push --mirror "$($json.target_org)/$dstProj/_git/$repo"
    } finally {
      Pop-Location
      Remove-Item -Recurse -Force "$repo.git"
    }
  }
}
Write-Host "All project repos migrated."
