param(
  [string]$ConfigPath = ".\config\orgs.json",
  [string]$ReportPath = ".\validation\repo-integrity-report-20251109-184401.txt",
  [string]$DetailsPath = ".\validation\repo-integrity-details.json"
)
$ErrorActionPreference = 'Stop'
# Load .env if present
$envPath = ".\.env"
if (Test-Path $envPath) { Get-Content $envPath | ForEach-Object { if ($_ -match '^\s*#' -or -not $_) { return } ; $k,$v = $_ -split '=',2; if ($k -and $v) { $env:$k = $v } } }
if (!(Test-Path $ConfigPath)) { throw "Missing $ConfigPath" }
if (-not $env:AZDO_PAT) { throw "Missing AZDO_PAT in environment or .env" }

$cfg = Get-Content $ConfigPath -Raw | ConvertFrom-Json
$pat = $env:AZDO_PAT

$results = @()
$total = 0; $passed = 0; $failed = 0
New-Item -Force -ItemType Directory (Split-Path $ReportPath) | Out-Null
"" > $ReportPath

function Get-AuthUrl([string]$url, [string]$token) { return ($url -replace '^https://', ('https://:' + $token + '@')) }

foreach ($proj in $cfg.projects) {
  $srcProj = $proj.source_project
  $tgtProj = $proj.target_project

  # Get repos via REST
  $B64 = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":" + $pat))
  $H = @{ Authorization = "Basic $B64" }
  $reposResp = Invoke-RestMethod -Headers $H -Uri "$($cfg.source_org)/$srcProj/_apis/git/repositories?api-version=7.0"
  $repos = $reposResp.value.name

  foreach ($repo in $repos) {
    $total++
    "=== Repo: {0}/{1} ===" -f $srcProj,$repo | Tee-Object -FilePath $ReportPath -Append | Out-Null

    $srcUrl = "$($cfg.source_org)/$srcProj/_git/$repo"
    $tgtUrl = "$($cfg.target_org)/$tgtProj/_git/$repo"
    $srcAuth = Get-AuthUrl $srcUrl $pat
    $tgtAuth = Get-AuthUrl $tgtUrl $pat

    # Remote refs
    $srcRefs = git ls-remote $srcAuth | Sort-Object
    $tgtRefs = (git ls-remote $tgtAuth | Sort-Object) 2>$null
    $mismatchRemote = 0
    if (Compare-Object -ReferenceObject $srcRefs -DifferenceObject $tgtRefs) {
      "✖ Remote refs mismatch" | Tee-Object -FilePath $ReportPath -Append | Out-Null
      $mismatchRemote = 1
    } else {
      "✔ Remote refs match ({0} refs)" -f ($srcRefs.Count) | Tee-Object -FilePath $ReportPath -Append | Out-Null
    }

    # Local deep check
    $tmp = New-Item -ItemType Directory -Path ([System.IO.Path]::GetTempPath() + [System.IO.Path]::GetRandomFileName())
    $srcDir = Join-Path $tmp.FullName "source.git"
    $tgtDir = Join-Path $tmp.FullName "target.git"
    git clone --mirror $srcAuth $srcDir | Out-Null
    git clone --mirror $tgtAuth $tgtDir | Out-Null 2>$null

    $fsckSrc = (git -C $srcDir fsck --full 2>&1)
    $fsckTgt = (git -C $tgtDir fsck --full 2>&1)
    if ($fsckSrc -and $fsckSrc -notmatch "dangling|No default references") { "✖ Source fsck warnings/errors: $fsckSrc" | Tee-Object -FilePath $ReportPath -Append | Out-Null }
    if ($fsckTgt -and $fsckTgt -notmatch "dangling|No default references") { "✖ Target fsck warnings/errors: $fsckTgt" | Tee-Object -FilePath $ReportPath -Append | Out-Null }

    function Get-ObjectsHash([string]$dir) {
      $objs = Get-ChildItem -Recurse -File -Path (Join-Path $dir "objects") -ErrorAction SilentlyContinue
      if (-not $objs) { return "NA" }
      $hashes = foreach ($f in $objs) { (Get-FileHash -Algorithm SHA1 -Path $f.FullName).Hash }
      $concat = ($hashes | Sort-Object) -join ""
      return ( [System.BitConverter]::ToString((New-Object -TypeName System.Security.Cryptography.SHA1Managed).ComputeHash([Text.Encoding]::UTF8.GetBytes($concat))).Replace("-", "").ToLower() )
    }
    $srcHash = Get-ObjectsHash $srcDir
    $tgtHash = Get-ObjectsHash $tgtDir

    $mismatchLocal = 0
    if ($srcHash -ne $tgtHash) {
      "✖ Local object store hash differs (src=$srcHash tgt=$tgtHash)" | Tee-Object -FilePath $ReportPath -Append | Out-Null
      $mismatchLocal = 1
    } else {
      "✔ Local object store hash identical (sha1=$srcHash)" | Tee-Object -FilePath $ReportPath -Append | Out-Null
    }

    if ($mismatchRemote -eq 0 -and $mismatchLocal -eq 0) {
      $status = "PASS"; $passed++
      "Repo integrity: PASS`n" | Tee-Object -FilePath $ReportPath -Append | Out-Null
    } else {
      $status = "FAIL"; $failed++
      "Repo integrity: FAIL`n" | Tee-Object -FilePath $ReportPath -Append | Out-Null
    }

    $results += [pscustomobject]@{
      project = $srcProj
      repo = $repo
      remote_match = ($mismatchRemote -eq 0)
      source_hash = $srcHash
      target_hash = $tgtHash
      local_match = ($mismatchLocal -eq 0)
      status = $status
    }

    # Auto-clean temp clones
    Remove-Item -Recurse -Force $tmp.FullName | Out-Null
  }
}

"SUMMARY" | Tee-Object -FilePath $ReportPath -Append | Out-Null
"--------" | Tee-Object -FilePath $ReportPath -Append | Out-Null
("Repos scanned: {0}" -f $total) | Tee-Object -FilePath $ReportPath -Append | Out-Null
("Passed: {0}" -f $passed) | Tee-Object -FilePath $ReportPath -Append | Out-Null
("Failed: {0}" -f $failed) | Tee-Object -FilePath $ReportPath -Append | Out-Null
("Report saved: {0}" -f $ReportPath) | Tee-Object -FilePath $ReportPath -Append | Out-Null

$out = [pscustomobject]@{ results = $results; summary = [pscustomobject]@{ scanned=$total; passed=$passed; failed=$failed } }
$out | ConvertTo-Json -Depth 6 | Set-Content $DetailsPath
Write-Host ("Details JSON: {0}" -f $DetailsPath)
