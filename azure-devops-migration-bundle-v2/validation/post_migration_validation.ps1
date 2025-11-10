param([string]$EnvFile = ".\.env")
if (Test-Path $EnvFile) { Get-Content $EnvFile | ?{$_ -notmatch '^\s*#' -and $_} | %{$k,$v=$_ -split '=',2; if($k){$env:$k=$v}} }
$H = @{ Authorization = "Basic " + [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":" + $env:AZDO_PAT)) }
function Count($uri){ (Invoke-RestMethod -Headers $H -Uri $uri).count }
$projS = "$($env:SOURCE_ORG)/$($env:SOURCE_PROJECT)"
$projT = "$($env:TARGET_ORG)/$($env:TARGET_PROJECT)"
$reposS = (Invoke-RestMethod -Headers $H -Uri "$projS/_apis/git/repositories?api-version=7.0").value.Count
$reposT = (Invoke-RestMethod -Headers $H -Uri "$projT/_apis/git/repositories?api-version=7.0").value.Count
Write-Host "Repos Source=$reposS Target=$reposT"
$buildS = (Invoke-RestMethod -Headers $H -Uri "$projS/_apis/build/definitions?api-version=7.0").count
$buildT = (Invoke-RestMethod -Headers $H -Uri "$projT/_apis/build/definitions?api-version=7.0").count
Write-Host "Build defs Source=$buildS Target=$buildT"
