param([string]$EnvFile = ".\.env")
if (Test-Path $EnvFile) { Get-Content $EnvFile | ?{$_ -notmatch '^\s*#' -and $_} | %{$k,$v=$_ -split '=',2; if($k){$env:$k=$v}} }
$Headers = @{ Authorization = "Basic " + [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":" + $env:AZDO_PAT)) }
$r = Invoke-RestMethod -Headers $Headers -Uri "$($env:SOURCE_ORG)/$($env:SOURCE_PROJECT)/_apis/serviceendpoint/endpoints?api-version=7.0"
$r.value | Select-Object name,type,id,url,@{n='authType';e={$_.authorization.parameters.authenticationType}},@{n='tenantid';e={$_.authorization.parameters.tenantid}},@{n='spn';e={$_.authorization.parameters.serviceprincipalid}} | Format-Table -Auto
