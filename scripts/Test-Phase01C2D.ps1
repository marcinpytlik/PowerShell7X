#Requires -Version 7.0
[CmdletBinding()]
param([string]$InputPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/FileSystemPath.psm1') -ErrorAction Stop
if (-not $InputPath) { $InputPath = Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
$InputPath = Resolve-InventoryPath $InputPath
$a = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json
$hash = (Get-FileHash -LiteralPath $InputPath).Hash
$temp = Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-' + [guid]::NewGuid())
try {
    $one = Join-Path $temp 'one.json'; $two = Join-Path $temp 'two.json'
    & (Join-Path $PSScriptRoot 'New-ModernizationBacklog.ps1') -InputPath $InputPath -OutputPath $one
    & (Join-Path $PSScriptRoot 'New-ModernizationBacklog.ps1') -InputPath $InputPath -OutputPath $two
    $c = Get-Content -LiteralPath $one -Raw | ConvertFrom-Json
    $csv1 = [IO.Path]::ChangeExtension($one,'.csv'); $csv2 = [IO.Path]::ChangeExtension($two,'.csv')
    if ((Get-FileHash $one).Hash -cne (Get-FileHash $two).Hash -or (Get-FileHash $csv1).Hash -cne (Get-FileHash $csv2).Hash -or (Get-FileHash $InputPath).Hash -cne $hash -or $c.matrixSha256 -cne $hash) { throw 'Determinism or integrity failed' }
    $issues = @($a.matrix | Where-Object expectedAvailability -In @('REMOVED','UNSUPPORTED','COMPATIBILITY_LAYER','WINDOWS_ONLY'))
    if ($issues.Count -ne 33 -or $c.backlog.Count -ne $issues.Count -or @(Import-Csv $csv1).Count -ne $issues.Count -or $c.statistics.priority1 -ne 7 -or $c.statistics.priority2 -ne 26 -or $c.unknownCells.Count -ne 369 -or $c.contextReview.Count -ne 41 -or $c.sourceCatalog.Count -ne 229) { throw 'Baseline coverage mismatch' }
    $source = @{}; foreach ($entry in $a.sourceCatalog) { $source.Add($entry.key,$entry) }
    $map = @{}; foreach ($row in $issues) { $map.Add(($row.key+'|'+$row.platform),$row) }
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($item in $c.backlog) {
        if (-not $seen.Add($item.id) -or -not $map.ContainsKey($item.id) -or $item.status -cne 'PROPOSED' -or $item.runtime -cne 'NOT_TESTED' -or -not $item.replacement -or -not $item.validation) { throw 'Invalid backlog item' }
        $row = $map[$item.id]
        if ($item.expectedAvailability -cne $row.expectedAvailability -or $item.groupCount -ne $row.groupCount -or ($item.references | ConvertTo-Json -Depth 10 -Compress) -cne ($source[$row.key].references | ConvertTo-Json -Depth 10 -Compress)) { throw 'Source trace mismatch' }
    }
    foreach ($prop in @('sourceCatalog','contextReview')) {
        if (($c.$prop | ConvertTo-Json -Depth 16 -Compress) -cne ($a.$prop | ConvertTo-Json -Depth 16 -Compress)) { throw "Preservation failure: $prop" }
    }
    $wmi = @($c.backlog | Where-Object id -EQ 'get-wmiobject|PS76_WINDOWS')[0]
    if ($wmi.replacement -cne 'Get-CimInstance' -or $wmi.priority -cne 'P1') { throw 'WMI migration rule mismatch' }
    $spo = @($c.backlog | Where-Object id -EQ 'connect-sposervice|PS76_WINDOWS')[0]
    if ($spo.strategy -cne 'DEPENDENCY_REVIEW') { throw 'SPO migration rule mismatch' }
    Write-Host 'PHASE 01C.2d PASS — 33 platform-specific proposals, 7 P1, 26 P2, deterministic JSON/CSV; runtime NOT_TESTED.'
} finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force } }
