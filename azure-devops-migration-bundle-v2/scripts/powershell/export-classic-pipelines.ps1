param([string]$EnvFile = ".\.env")
$ErrorActionPreference = 'Stop'
if (Test-Path $EnvFile) { Get-Content $EnvFile | ?{$_ -notmatch '^\s*#' -and $_} | %{$k,$v=$_ -split '=',2; if($k){$env:$k=$v}} }
$Headers = @{ Authorization = "Basic " + [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":" + $env:AZDO_PAT)) }
Invoke-RestMethod -Headers $Headers -Uri "$($env:SOURCE_ORG)/$($env:SOURCE_PROJECT)/_apis/build/definitions?api-version=7.0" | ConvertTo-Json -Depth 20 | Set-Content export.build-definitions.json
try {
  Invoke-RestMethod -Headers $Headers -Uri "$($env:SOURCE_ORG)/$($env:SOURCE_PROJECT)/_apis/release/definitions?api-version=7.0" | ConvertTo-Json -Depth 20 | Set-Content export.release-definitions.json
} catch {
  Write-Warning "Release API may require different permissions or preview API."
}
