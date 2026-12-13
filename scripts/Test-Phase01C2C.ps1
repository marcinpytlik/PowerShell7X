#Requires -Version 7.0
[CmdletBinding()]
param([string]$InputPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/FileSystemPath.psm1') -ErrorAction Stop
if (-not $InputPath) { $InputPath = Join-Path $root 'artifacts/phase-01c2b/classified-command-catalog.json' }
$InputPath = Resolve-InventoryPath $InputPath
$a = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json
$hash = (Get-FileHash -LiteralPath $InputPath).Hash
$temp = Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-' + [guid]::NewGuid())
try {
    $one = Join-Path $temp 'one.json'; $two = Join-Path $temp 'two.json'
    & (Join-Path $PSScriptRoot 'New-PlatformCompatibilityMatrix.ps1') -InputPath $InputPath -OutputPath $one
    & (Join-Path $PSScriptRoot 'New-PlatformCompatibilityMatrix.ps1') -InputPath $InputPath -OutputPath $two
    $c = Get-Content -LiteralPath $one -Raw | ConvertFrom-Json
    $csv = @(Import-Csv -LiteralPath ([IO.Path]::ChangeExtension($one,'.csv')))
    if ((Get-FileHash $one).Hash -cne (Get-FileHash $two).Hash -or (Get-FileHash ([IO.Path]::ChangeExtension($one,'.csv'))).Hash -cne (Get-FileHash ([IO.Path]::ChangeExtension($two,'.csv'))).Hash -or (Get-FileHash $InputPath).Hash -cne $hash -or $c.classifiedSha256 -cne $hash) { throw 'Determinism or integrity failed' }
    if ($c.matrix.Count -ne 564 -or $c.contextReview.Count -ne 41 -or $c.sourceCatalog.Count -ne 229 -or $csv.Count -ne $c.matrix.Count) { throw 'Baseline coverage mismatch' }
    if (($c.sourceCatalog | ConvertTo-Json -Depth 14 -Compress) -cne ($a.commands | ConvertTo-Json -Depth 14 -Compress)) { throw 'Source trace mismatch' }
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $map = @{}; foreach ($entry in $a.commands) { $map.Add($entry.key,$entry) }
    foreach ($row in $c.matrix) {
        if (-not $seen.Add($row.key+'|'+$row.platform) -or $row.platform -cnotin @('WINPS51','PS76_WINDOWS','PS76_LINUX') -or $row.discovery -cne 'NOT_TESTED' -or $row.execution -cne 'NOT_TESTED') { throw 'Invalid matrix cell' }
        if ($map[$row.key].route -cne 'COMPATIBILITY_CANDIDATE' -or $row.effectiveName -cne $map[$row.key].effectiveName -or ($row.securityFlags -join '|') -cne ($map[$row.key].securityFlags -join '|')) { throw 'Matrix trace mismatch' }
    }
    foreach ($entry in $a.commands) {
        if ($entry.route -eq 'COMPATIBILITY_CANDIDATE') {
            foreach ($profile in $c.profiles) { if (-not $seen.Contains($entry.key+'|'+$profile.id)) { throw 'Missing cell' } }
        } elseif (@($c.contextReview | Where-Object key -EQ $entry.key).Count -ne 1) { throw 'Missing review entry' }
    }
    $checks = @{'get-wmiobject|WINPS51'='NATIVE';'get-wmiobject|PS76_WINDOWS'='REMOVED';'get-ciminstance|PS76_LINUX'='UNSUPPORTED';'cd|PS76_WINDOWS'='NATIVE';'notepad|PS76_LINUX'='EXTERNAL_DEPENDENCY'}
    foreach ($key in $checks.Keys) {
        $row = @($c.matrix | Where-Object { ($_.key+'|'+$_.platform) -ieq $key })
        if ($row.Count -ne 1 -or $row[0].expectedAvailability -cne $checks[$key]) { throw "Rule check failed: $key" }
    }
    Write-Host 'PHASE 01C.2c PASS — 564 cells, 41 context review, 229 source identities; deterministic JSON/CSV; runtime NOT_TESTED.'
} finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force } }
