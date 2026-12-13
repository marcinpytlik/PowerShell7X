#Requires -Version 7.0
[CmdletBinding()]
param([Parameter(Mandatory)][string]$UpstreamPath,[string]$InputPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $InputPath) { $InputPath = Join-Path $root 'artifacts/phase-01c1b/command-inventory.json' }
$raw = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json
$before = (Get-FileHash -LiteralPath $InputPath).Hash
$temp = Join-Path ([IO.Path]::GetTempPath()) ("PowerShell7X-" + [guid]::NewGuid())
try {
    $one = Join-Path $temp 'one.json'; $two = Join-Path $temp 'two.json'; $diag = Join-Path $temp 'diag.json'
    & (Join-Path $PSScriptRoot 'New-NormalizedCommandInventory.ps1') -InputPath $InputPath -OutputPath $one
    & (Join-Path $PSScriptRoot 'New-NormalizedCommandInventory.ps1') -InputPath $InputPath -OutputPath $two
    & (Join-Path $PSScriptRoot 'Get-ParserDiagnostics.ps1') -UpstreamPath $UpstreamPath -OutputPath $diag
    $n = Get-Content -LiteralPath $one -Raw | ConvertFrom-Json
    $d = Get-Content -LiteralPath $diag -Raw | ConvertFrom-Json
    if ((Get-FileHash $one).Hash -cne (Get-FileHash $two).Hash -or (Get-FileHash $InputPath).Hash -cne $before -or $n.rawSha256 -cne $before) { throw 'Determinism or raw preservation failed' }
    if ($n.records.Count -ne $raw.occurrences.Count -or $n.statistics.raw -ne ($n.statistics.excluded+$n.statistics.candidate+$n.statistics.review)) { throw 'Record conservation failed' }
    $seen = [System.Collections.Generic.HashSet[int]]::new()
    foreach ($record in $n.records) {
        $i = [int]$record.rawIndex
        if ($i -lt 0 -or $i -ge $raw.occurrences.Count -or -not $seen.Add($i)) { throw 'Invalid raw index' }
        $hit = $raw.occurrences[$i]
        if ($record.originalName -cne $hit.name -or $record.path -cne $hit.path -or $record.blobSha -cne $hit.blobSha -or $record.line -ne $hit.line -or $record.method -cne $hit.method) { throw 'Trace mismatch' }
        if ($record.originalName -match '^LON-[A-Z0-9]+$|^Right-click$' -and $record.class -ne 'EXCLUDED') { throw 'Known false positive retained' }
        if ($record.originalName -ieq 'Where' -and $record.canonicalName -cne 'Where-Object') { throw 'Alias normalization failed' }
    }
    $grouped = [System.Collections.Generic.HashSet[int]]::new()
    foreach ($group in $n.groups) {
        foreach ($i in $group.rawIndices) {
            if ($i -lt 0 -or $i -ge $n.records.Count -or -not $grouped.Add([int]$i)) { throw 'Duplicate or invalid group membership' }
            $record = $n.records[$i]
            if ($record.class -eq 'EXCLUDED' -or $record.path -cne $group.path -or $record.line -ne $group.line -or $record.canonicalName -ine $group.canonicalName) { throw 'Group mismatch' }
        }
    }
    if ($grouped.Count -ne ($n.records.Count-$n.statistics.excluded)) { throw 'Group coverage failed' }
    if ($d.upstreamCommit -cne $raw.upstreamCommit) { throw 'Diagnostic baseline mismatch' }
    foreach ($source in $raw.coverage) {
        $errors = @($d.diagnostics | Where-Object path -CEQ $source.path)
        if ($errors.Count -ne $source.parserErrors) { throw "Parser count mismatch: $($source.path)" }
        foreach ($e in $errors) { if ($e.blobSha -cne $source.blobSha -or $e.line -lt 1 -or $e.column -lt 1 -or $e.classification -cnotin @('REVIEW_REQUIRED','DOCUMENTATION_PLACEHOLDER')) { throw 'Diagnostic trace mismatch' } }
    }
    Write-Host "PHASE 01C.1a PASS — $($n.records.Count) raw records preserved, $($n.groups.Count) groups, $($d.diagnostics.Count) parser diagnostics; runtime NOT_TESTED."
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
