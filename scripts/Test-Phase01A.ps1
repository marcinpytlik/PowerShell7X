#Requires -Version 7.0
[CmdletBinding()]
param([string]$UpstreamPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$m = Get-Content -LiteralPath (Join-Path $root 'docs/audit/upstream-inventory.json') -Raw | ConvertFrom-Json
$csv = @(Import-Csv -LiteralPath (Join-Path $root 'docs/audit/upstream-inventory.csv'))
function Assert-Inventory([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
}
Assert-Inventory ($m.schemaVersion -eq 1) 'Schema version'
Assert-Inventory ($m.upstream.commit -ceq 'd0057f27222e9084e9555e1f184831627e023908') 'Pinned commit'
Assert-Inventory ($m.upstream.tree -ceq '1b2ab7ecf416b10ebd6f20617b2503d5ab2e3f23' -and -not $m.upstream.truncated) 'Tree baseline'
Assert-Inventory ($m.files.Count -eq 101 -and $csv.Count -eq $m.files.Count -and $m.counts.blobs -eq $m.files.Count) 'File count'
$paths = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
$keys = @{}
foreach ($f in $m.files) {
    Assert-Inventory ($paths.Add($f.path)) "Duplicate path: $($f.path)"
    Assert-Inventory ($f.blobSha -cmatch '^[0-9a-f]{40}$' -and $f.size -ge 0) "Invalid metadata: $($f.path)"
    Assert-Inventory ($f.kind -cin @('lab','answer-key','demo-asset','lab-asset','repository')) "Invalid kind: $($f.path)"
    $keys[$f.path] = $f
    if ($f.kind -eq 'lab') {
        $pair = $f.path -replace '/LAB_', '/LAB_AK_'
        Assert-Inventory ($m.files.path -ccontains $pair) "Missing answer key: $pair"
    }
}
$csvPaths = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
foreach ($row in $csv) {
    Assert-Inventory ($csvPaths.Add($row.Path) -and $paths.Contains($row.Path)) "CSV path: $($row.Path)"
    $f = $keys[$row.Path]
    Assert-Inventory ($row.BlobSha -ceq $f.blobSha -and [long]$row.Size -eq $f.size -and $row.Kind -ceq $f.kind -and [string]$row.Module -ceq [string]$f.module) "CSV mismatch: $($row.Path)"
}
foreach ($kind in @('lab','answer-key','demo-asset','lab-asset','repository')) {
    $count = @($m.files | Where-Object kind -CEQ $kind).Count
    Assert-Inventory ($count -eq $m.counts.PSObject.Properties[$kind].Value) "Category count: $kind"
}
Assert-Inventory ($m.counts.lab -eq 12 -and $m.counts.'answer-key' -eq 12) 'Lab totals'
Assert-Inventory (($m.files | Measure-Object -Property size -Sum).Sum -eq $m.counts.bytes) 'Byte total'
Assert-Inventory ($m.modules.Count -eq 11) 'Module count'
foreach ($i in 1..11) {
    $module = 'M{0:D2}' -f $i
    $row = @($m.modules | Where-Object module -CEQ $module)
    Assert-Inventory ($row.Count -eq 1) "Missing or duplicate module: $module"
    foreach ($kind in @('lab','answer-key','demo-asset','lab-asset')) {
        $count = @($m.files | Where-Object { $_.module -ceq $module -and $_.kind -ceq $kind }).Count
        Assert-Inventory ($count -eq $row[0].PSObject.Properties[$kind].Value) "Module count: $module/$kind"
    }
}
if ($UpstreamPath) {
    $actualTree = git -C $UpstreamPath rev-parse "$($m.upstream.commit)^{tree}"
    Assert-Inventory ($LASTEXITCODE -eq 0 -and $actualTree -ceq $m.upstream.tree) 'Independent tree SHA'
    $lines = @(git -C $UpstreamPath -c core.quotePath=false ls-tree -r -l $m.upstream.commit)
    Assert-Inventory ($LASTEXITCODE -eq 0 -and $lines.Count -eq $m.files.Count) 'Independent file count'
    foreach ($line in $lines) {
        Assert-Inventory ($line -match '^\d+ blob ([0-9a-f]{40})\s+(\d+)\t(.+)$') "Invalid ls-tree row: $line"
        $hash = $Matches[1]; $size = [long]$Matches[2]; $path = $Matches[3]
        Assert-Inventory ($paths.Contains($path)) "Unknown upstream file: $path"
        Assert-Inventory ($keys[$path].blobSha -ceq $hash -and $keys[$path].size -eq $size) "Upstream mismatch: $path"
    }
    Write-Host 'A05 independent Git comparison PASS'
} else { Write-Host 'A05 independent Git comparison SKIPPED (no UpstreamPath)' }
Write-Host "PHASE 01A PASS — $($m.files.Count) files, $($m.modules.Count) modules, $($m.counts.lab) labs, $($m.counts.'answer-key') answer keys."
exit 0
