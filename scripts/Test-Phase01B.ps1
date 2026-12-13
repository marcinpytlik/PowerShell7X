#Requires -Version 7.0
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$m = Get-Content -LiteralPath (Join-Path $root 'docs/audit/upstream-inventory.json') -Raw | ConvertFrom-Json
$a = Get-Content -LiteralPath (Join-Path $root 'docs/audit/lab-content-audit.json') -Raw | ConvertFrom-Json
if ($a.schemaVersion -ne 1 -or $a.upstreamCommit -cne $m.upstream.commit -or $a.pairs.Count -ne 12) { throw 'Baseline or pair count mismatch' }
$paths = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
$ids = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
foreach ($p in $a.pairs) {
    if (-not $ids.Add($p.id) -or $p.sources.Count -ne 2 -or $p.runtime -cne 'NOT_TESTED' -or $p.priority -cnotin @('medium','high') -or [string]::IsNullOrWhiteSpace($p.observation) -or [string]::IsNullOrWhiteSpace($p.modernization)) { throw "Invalid pair $($p.id)" }
    if (@($p.sources | Where-Object kind -CEQ 'lab').Count -ne 1 -or @($p.sources | Where-Object kind -CEQ 'answer-key').Count -ne 1) { throw "Invalid source kinds $($p.id)" }
    foreach ($s in $p.sources) {
        if (-not $paths.Add($s.path)) { throw "Duplicate $($s.path)" }
        if ($s.path -notmatch 'LAB_(?:AK_)?(\d+[AB]?)_' -or $Matches[1] -cne $p.id) { throw "Wrong pair $($s.path)" }
        $entry = @($m.files | Where-Object path -CEQ $s.path)
        if ($entry.Count -ne 1 -or $entry[0].blobSha -cne $s.blobSha -or $entry[0].kind -cne $s.kind) { throw "Source mismatch $($s.path)" }
    }
}
if ($paths.Count -ne 24) { throw 'Source coverage' }
Write-Host 'PHASE 01B PASS — 24 references, 12 pairs; runtime NOT_TESTED.'
exit 0
