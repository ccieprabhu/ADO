<#
Guidance for syncing Artifacts. Adjust per ecosystem and authenticate with PAT.
#>
param([string]$EnvFile = ".\.env")
if (Test-Path $EnvFile) { Get-Content $EnvFile | ?{$_ -notmatch '^\s*#' -and $_} | %{$k,$v=$_ -split '=',2; if($k){$env:$k=$v}} }
Write-Host "NuGet example:"
Write-Host " dotnet nuget add source `"$($env:SOURCE_ORG)/_packaging/$($env:SOURCE_FEED)/nuget/v3/index.json`" -n src"
Write-Host " dotnet nuget add source `"$($env:TARGET_ORG)/_packaging/$($env:TARGET_FEED)/nuget/v3/index.json`" -n dst"
Write-Host " for each package/version: dotnet nuget push <nupkg> --source dst"
Write-Host "npm example: set registry to target feed and npm publish"
Write-Host "Universal packages: use 'az artifacts universal download/publish'"
