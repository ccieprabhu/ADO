param([string]$EnvFile = ".\.env")
$ErrorActionPreference = 'Stop'
if (Test-Path $EnvFile) {
  Get-Content $EnvFile | ForEach-Object {
    if ($_ -match "^\s*#") { return }
    if ($_ -match "^\s*$") { return }
    $k,$v = $_ -split "=",2
    if ($k -and $v) { setx $k $v > $null; $env:$k = $v }
  }
}
$pair = ":" + $env:AZDO_PAT
$B64 = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($pair))
$Headers = @{ Authorization = "Basic $B64" }
Invoke-RestMethod -Headers $Headers -Uri "$($env:SOURCE_ORG)/_apis/distributedtask/variablegroups?api-version=7.0" | ConvertTo-Json -Depth 20 | Set-Content export.variablegroups.json
Write-Host "Saved to export.variablegroups.json"
