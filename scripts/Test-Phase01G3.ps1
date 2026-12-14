#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-Phase01G2.ps1')
$root=Split-Path -Parent $PSScriptRoot
function Read-Json([string]$relative) {Get-Content -LiteralPath (Join-Path $root $relative) -Raw | ConvertFrom-Json -DateKind String}
$path='docs/modernization/acceptance-manifest.json'
$commit='f35740e5b5a4f219fc425a004f23469fe9e75424'
$tree='7339f53ba891e7b3e8162afe4861f50fc31a0fcf'
$expectedPaths=@(
    'docs/modernization/consolidated-backlog.json'
    'docs/modernization/delivery-roadmap.json'
    'docs/modernization/CONSOLIDATED-BACKLOG.md'
    'docs/modernization/TRACEABILITY-MATRIX.md'
    'docs/modernization/DELIVERY-ROADMAP.md'
    'scripts/Test-Phase01G1.ps1'
    'scripts/Test-Phase01G2.ps1'
)
$actualTree=git -C $root rev-parse ($commit+'^{tree}')
if ($LASTEXITCODE -ne 0 -or $actualTree -cne $tree) {throw 'Accepted tree mismatch'}
$blobs=@{}
foreach ($relative in $expectedPaths) {
    $blob=git -C $root rev-parse ($commit+':'+$relative)
    if ($LASTEXITCODE -ne 0 -or $blob -cnotmatch '^[0-9a-f]{40}$') {throw 'Baseline blob unavailable'}
    # Apply Git's path-specific clean normalization (including checkout EOL rules).
    $working=git -C $root hash-object --path=$relative -- (Join-Path $root $relative)
    if ($LASTEXITCODE -ne 0 -or $working -cne $blob) {throw "Working payload differs: $relative"}
    $blobs[$relative]=$blob
}
$backlog=Read-Json 'docs/modernization/consolidated-backlog.json'
$roadmap=Read-Json 'docs/modernization/delivery-roadmap.json'
function Assert-Acceptance($m) {
    if ($m.schemaVersion -ne 1 -or $m.scope -cne 'MODERNIZATION_PLAN_ACCEPTANCE' -or $m.acceptedCommit -cne $commit -or $m.acceptedTree -cne $tree -or $m.evidence -cne 'REPORTED_LOCAL_VALIDATION' -or $m.status -cne 'STRUCTURAL_ACCEPTANCE_PENDING' -or $m.execution -cne 'NOT_TESTED') {throw 'Invalid manifest header'}
    if ($m.payloads.Count -ne $expectedPaths.Count) {throw 'Invalid payload set'}
    $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($p in $m.payloads) {
        if ($p.path -cnotin $expectedPaths -or -not $seen.Add($p.path) -or $p.blobSha -cne $blobs[$p.path]) {throw 'Invalid payload identity'}
    }
    $c=$m.counts
    if ($c.sourceRecords -ne 98 -or $c.sourceRecords -ne $backlog.sourceEntries.Count -or $c.packages -ne 14 -or $c.packages -ne $backlog.packages.Count -or $c.packages -ne $roadmap.packages.Count -or $c.waves -ne 5 -or $c.waves -ne @($roadmap.packages.wave | Sort-Object -Unique).Count -or $c.sourceLinks -ne 111 -or $c.sourceLinks -ne $roadmap.sourceLinks.Count -or $c.prerequisites -ne 26 -or $c.prerequisites -ne @($roadmap.sourceLinks | Where-Object kind -CEQ 'PREREQUISITE').Count -or $c.traceReferences -ne 85 -or $c.traceReferences -ne @($roadmap.sourceLinks | Where-Object kind -CEQ 'TRACE_REFERENCE').Count -or $c.reviewObligations -ne 3 -or $c.reviewObligations -ne $roadmap.reviewObligations.Count -or $c.previousNegativeCases -ne 18) {throw 'Invalid acceptance counts'}
    $a=@($backlog.packages.id | Sort-Object)
    $b=@($roadmap.packages.id | Sort-Object)
    if (($a -join '|') -cne ($b -join '|')) {throw 'Package identity mismatch'}
    if ($m.compatibility -cne 'RECONCILED_REPORTED_LOCAL' -or $m.compatibility -cne $backlog.compatibilityReconciliation.status -or $m.handoff -cne '01H' -or @($roadmap.reviewObligations | Where-Object {$_.targetPhase -cne '01H' -or $_.status -cne 'REVIEW_REQUIRED' -or $_.execution -cne 'NOT_TESTED'}).Count -ne 0) {throw 'Invalid handoff'}
    foreach ($p in @($backlog.packages)+@($roadmap.packages)) {
        if ($p.status -cne 'PLANNED' -or $p.execution -cne 'NOT_TESTED') {throw 'Invalid execution'}
    }
}
$m=Read-Json $path
Assert-Acceptance $m
Write-Host '7 pinned payloads, accepted tree, 98 records, 14 packages, 111 links, 3 review obligations PASS'
foreach ($case in @('wrong accepted tree','changed blob','missing payload','duplicate payload','changed counts','fabricated handoff')) {
    $bad=Read-Json $path
    switch ($case) {
        'wrong accepted tree' {$bad.acceptedTree='wrong'}
        'changed blob' {$bad.payloads[0].blobSha='wrong'}
        'missing payload' {$bad.payloads=@($bad.payloads | Select-Object -Skip 1)}
        'duplicate payload' {$bad.payloads[1]=$bad.payloads[0]}
        'changed counts' {$bad.counts.sourceLinks=110}
        'fabricated handoff' {$bad.handoff='CLOSED'}
    }
    $rejected=$false
    try {Assert-Acceptance $bad} catch {
        if ($_.Exception.Message -cin @('Invalid manifest header','Invalid payload set','Invalid payload identity','Invalid acceptance counts','Invalid handoff')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid acceptance accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
Write-Host 'PHASE 01G.3 PASS - 7 pinned payloads, 98 records, 14 packages, 5 waves, 111 links, 6 negative cases; execution NOT_TESTED.'
