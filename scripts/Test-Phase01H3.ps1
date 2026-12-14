#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][string]$UpstreamPath)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
function Invoke-Gate([string]$name,[string[]]$arguments=@()) {
    & pwsh -NoProfile -File (Join-Path $PSScriptRoot $name) @arguments
    if ($LASTEXITCODE -ne 0) {throw "Regression failed: $name"}
}
Invoke-Gate 'Test-Phase00.ps1'
Invoke-Gate 'Test-Phase01A.ps1' @('-UpstreamPath',$UpstreamPath)
Invoke-Gate 'Test-Phase01B.ps1'
Invoke-Gate 'Test-Phase01H2.ps1'
function Read-Json([string]$relative) {Get-Content -LiteralPath (Join-Path $root $relative) -Raw | ConvertFrom-Json -DateKind String}
$commit='82ca1f4d867e5927434156f1adf2af32368b2074'
$tree='491ad8f49a7308df3488a0d5931fbbdb16e51c0f'
$actualTree=git -C $root rev-parse ($commit+'^{tree}')
if ($LASTEXITCODE -ne 0 -or $actualTree -cne $tree) {throw 'Baseline tree mismatch'}
$expectedPaths=@(
    'docs/audit/final-evidence-register.json'
    'docs/audit/training-architecture-handoff.json'
    'docs/audit/FINAL-EVIDENCE-REGISTER.md'
    'docs/audit/FINAL-AUDIT-REPORT.md'
    'docs/audit/TRAINING-ARCHITECTURE-HANDOFF.md'
    'docs/audit/upstream-inventory.json'
    'docs/audit/upstream-inventory.csv'
    'docs/audit/lab-content-audit.json'
    'scripts/Test-Phase01H1.ps1'
    'scripts/Test-Phase01H2.ps1'
    'scripts/Test-Phase01A.ps1'
    'scripts/Test-Phase01B.ps1'
)
$blobs=@{}
foreach ($relative in $expectedPaths) {
    $blob=git -C $root rev-parse ($commit+':'+$relative)
    if ($LASTEXITCODE -ne 0 -or $blob -cnotmatch '^[0-9a-f]{40}$') {throw 'Baseline blob unavailable'}
    $working=git -C $root hash-object "--path=$relative" -- (Join-Path $root $relative)
    if ($LASTEXITCODE -ne 0 -or $working -cne $blob) {throw "Working payload differs: $relative"}
    $blobs[$relative]=$blob
}
$path='docs/audit/final-acceptance-manifest.json'
$handoff=Read-Json 'docs/audit/training-architecture-handoff.json'
$register=Read-Json 'docs/audit/final-evidence-register.json'
$expectedFiles=@{
    '01C.3i'=@('acceptance-report.json','compatibility-audit.md','reconciled-matrix.csv','reconciled-matrix.json','reconciliation-summary.csv')
    '01C.4f'=@('runtime-compatibility-matrix.csv','runtime-compatibility-matrix.json','RUNTIME-COMPATIBILITY-REPORT.md')
}
function Assert-FinalManifest($a) {
    if ($a.schemaVersion -ne 1 -or $a.scope -cne 'FINAL_UPSTREAM_AUDIT_ACCEPTANCE' -or $a.baselineCommit -cne $commit -or $a.baselineTree -cne $tree -or $a.upstreamCommit -cne $register.upstreamCommit -or $a.decision -cne 'READY_FOR_ARCHITECTURE_PENDING_FINAL_ACCEPTANCE' -or $a.execution -cne 'NOT_TESTED' -or $a.nextPhase -cne '02') {throw 'Invalid final header'}
    if ($a.payloads.Count -ne $expectedPaths.Count) {throw 'Invalid final payload set'}
    $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($p in $a.payloads) {
        if ($p.path -cnotin $expectedPaths -or -not $seen.Add($p.path) -or $p.blobSha -cne $blobs[$p.path]) {throw 'Invalid final payload identity'}
    }
    $c=$a.counts
    if ($c.stages -ne 7 -or $c.stages -ne $register.stages.Count -or $c.acceptanceRecords -ne 9 -or $c.acceptanceRecords -ne @($register.stages.sources).Count -or $c.sourceRecords -ne 98 -or $c.sourceRecords -ne $handoff.backlog.records -or $c.packages -ne 14 -or $c.packages -ne $handoff.backlog.packages -or $c.sourceLinks -ne 111 -or $c.sourceLinks -ne $handoff.backlog.links -or $c.openDeliveryItems -ne 7 -or $c.openDeliveryItems -ne $handoff.deliveryItems.Count -or $c.localManifests -ne 2 -or $c.localPayloads -ne 8 -or $c.previousNegativeCases -ne 90) {throw 'Invalid final counts'}
    if ($a.localEvidence.Count -ne 2) {throw 'Invalid local evidence'}
    $seen=@{}
    foreach ($p in $a.localEvidence) {
        $o=@($handoff.localEvidence.packages | Where-Object phase -CEQ $p.phase)
        if ($o.Count -ne 1 -or $seen.ContainsKey($p.phase)) {throw 'Invalid local evidence'}
        $seen[$p.phase]=$true
        foreach ($k in @('path','manifest','manifestSha256','filesVerified')) {
            if ($p.$k -cne $o[0].$k) {throw 'Invalid local evidence'}
        }
    }
}
function Assert-LocalPayloadSet($p,$m) {
    $expected=@($expectedFiles[$p.phase] | Sort-Object)
    $actual=@($m.files.name | Sort-Object)
    if ($m.schemaVersion -ne 1 -or $m.phase -cne $p.phase -or $m.files.Count -ne $p.filesVerified -or ($expected -join '|') -cne ($actual -join '|')) {throw 'Invalid local payload set'}
}
$a=Read-Json $path
Assert-FinalManifest $a
$total=0
foreach ($p in $a.localEvidence) {
    $dir=Join-Path $root $p.path
    $manifestPath=Join-Path $dir $p.manifest
    if ((Get-FileHash -LiteralPath $manifestPath -Algorithm SHA256).Hash -cne $p.manifestSha256) {throw "Local manifest hash mismatch: $($p.phase)"}
    $m=Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json -DateKind String
    Assert-LocalPayloadSet $p $m
    foreach ($entry in $m.files) {
        $file=Join-Path $dir $entry.name
        if ((Get-Item -LiteralPath $file).Length -ne $entry.bytes -or (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -cne $entry.sha256) {throw "Local payload mismatch: $file"}
        $total++
    }
    Write-Host "Local evidence $($p.phase): $($p.filesVerified) payloads, pinned manifest SHA256 PASS"
}
if ($total -ne 8) {throw 'Local payload count mismatch'}
Write-Host '12 pinned tracked payloads, 2 pinned local manifests, 8 local payloads, 7 open delivery obligations PASS'
foreach ($case in @('wrong baseline tree','missing tracked payload','changed blob','changed counts','changed local manifest','fabricated acceptance')) {
    $bad=Read-Json $path
    switch ($case) {
        'wrong baseline tree' {$bad.baselineTree='wrong'}
        'missing tracked payload' {$bad.payloads=@($bad.payloads | Select-Object -Skip 1)}
        'changed blob' {$bad.payloads[0].blobSha='wrong'}
        'changed counts' {$bad.counts.openDeliveryItems=0}
        'changed local manifest' {$bad.localEvidence[0].manifestSha256='wrong'}
        'fabricated acceptance' {$bad.decision='FULL_RUNTIME_ACCEPTED'}
    }
    $rejected=$false
    try {Assert-FinalManifest $bad} catch {
        if ($_.Exception.Message -cin @('Invalid final header','Invalid final payload set','Invalid final payload identity','Invalid final counts','Invalid local evidence')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid final acceptance accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
Write-Host 'PHASE 01H.3 PASS - independent upstream Git, 12 tracked payloads, 2 local manifests, 8 local payloads, 7 delivery obligations, 6 negative cases; no runtime rerun.'
