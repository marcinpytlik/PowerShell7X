#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-Phase01H1.ps1')
$root=Split-Path -Parent $PSScriptRoot
function Read-Json([string]$relative) {Get-Content -LiteralPath (Join-Path $root $relative) -Raw | ConvertFrom-Json -DateKind String}
$path='docs/audit/training-architecture-handoff.json'
$sourcePath='docs/audit/final-evidence-register.json'
$commit='ce2097eba9d5b99660ba61f93e90c8a3307ffa2c'
$tree='2ee1fdd72acce3e18bcd04c69965f356d81e7531'
$blob='40f91b5f151d24279e624c5540ceabf97d2f80b1'
$actualTree=git -C $root rev-parse ($commit+'^{tree}')
if ($LASTEXITCODE -ne 0 -or $actualTree -cne $tree) {throw 'Handoff baseline tree mismatch'}
$actualBlob=git -C $root rev-parse ($commit+':'+$sourcePath)
if ($LASTEXITCODE -ne 0 -or $actualBlob -cne $blob) {throw 'Evidence baseline mismatch'}
$working=git -C $root hash-object "--path=$sourcePath" -- (Join-Path $root $sourcePath)
if ($LASTEXITCODE -ne 0 -or $working -cne $blob) {throw 'Evidence register changed'}
$reg=Read-Json $sourcePath
$backlog=Read-Json 'docs/modernization/consolidated-backlog.json'
$roadmap=Read-Json 'docs/modernization/delivery-roadmap.json'
$expected=@($reg.openItems | Where-Object id -CNE 'OPEN08')
$hashes=@{'01C.3i'='54512A065F2CCE1D870A680ED18D311BDA3A7C5FABF7CCA8F81CBC20DA45C2F7';'01C.4f'='4A65F9A6C3C50852AF9CB8E593B27DC26DDDFD750EE9A8086EE88F8E796A280E'}
$names=@{'01C.3i'='acceptance-manifest.json';'01C.4f'='runtime-acceptance-manifest.json'}
$counts=@{'01C.3i'=5;'01C.4f'=3}
function Assert-Handoff($a) {
    if ($a.schemaVersion -ne 1 -or $a.scope -cne 'AUDIT_TO_TRAINING_ARCHITECTURE' -or $a.baselineCommit -cne $commit -or $a.baselineTree -cne $tree -or $a.evidenceRegisterBlobSha -cne $blob -or $a.upstreamCommit -cne $reg.upstreamCommit -or $a.decision -cne 'READY_FOR_ARCHITECTURE_PENDING_FINAL_ACCEPTANCE' -or $a.execution -cne 'NOT_TESTED') {throw 'Invalid header'}
    $ev=$a.localEvidence
    if ($ev.status -cne 'PAYLOAD_INTEGRITY_PASS_REPORTED_LOCAL' -or $ev.date -cne '2026-12-14' -or $ev.filesVerified -ne 8 -or $ev.packages.Count -ne 2 -or [string]::IsNullOrWhiteSpace($ev.limit)) {throw 'Invalid local evidence'}
    $seen=@{}
    foreach ($p in $ev.packages) {
        if (-not $hashes.ContainsKey($p.phase) -or $seen.ContainsKey($p.phase)) {throw 'Invalid local evidence'}
        $seen[$p.phase]=$true
        $original=@($reg.localPackages | Where-Object phase -CEQ $p.phase)
        if ($original.Count -ne 1 -or $p.path -cne $original[0].path -or $p.status -cne 'PAYLOAD_INTEGRITY_PASS_REPORTED_LOCAL' -or $p.manifest -cne $names[$p.phase] -or $p.manifestSha256 -cne $hashes[$p.phase] -or $p.filesVerified -ne $counts[$p.phase]) {throw 'Invalid local evidence'}
    }
    if ($a.open08.id -cne 'OPEN08' -or $a.open08.status -cne 'CLOSED_FINAL_PAYLOAD_INTEGRITY_SCOPE' -or $a.open08.owner -cne 'Repository owner' -or $a.open08.retentionPhase -cne '12' -or [string]::IsNullOrWhiteSpace($a.open08.limit)) {throw 'Invalid OPEN08 disposition'}
    if ($a.deliveryItems.Count -ne 7) {throw 'Invalid delivery set'}
    $seen=@{}
    foreach ($o in $a.deliveryItems) {
        $original=@($expected | Where-Object id -CEQ $o.id)
        if ($original.Count -ne 1 -or $seen.ContainsKey($o.id)) {throw 'Invalid delivery set'}
        $seen[$o.id]=$true
        foreach ($k in @('title','observation','owner','targetPhase','gate')) {
            if ($o.$k -cne $original[0].$k) {throw 'Changed delivery obligation'}
        }
        if (($o.supportingPhases -join '|') -cne ($original[0].supportingPhases -join '|') -or $o.status -cne 'OPEN' -or $o.execution -cne 'NOT_TESTED' -or $o.disposition -cne 'DEFERRED_TO_DELIVERY_PENDING_FINAL_ACCEPTANCE') {throw 'Changed delivery obligation'}
    }
    if ($a.architectureGates.Count -ne 6 -or @($a.architectureGates | Where-Object {[string]::IsNullOrWhiteSpace($_)}).Count -ne 0 -or @($a.architectureGates | Sort-Object -Unique).Count -ne 6) {throw 'Invalid architecture gates'}
    $rt=$a.runtime
    foreach ($k in @('cells','pass','blocked','skipped','scope')) {if ($rt.$k -cne $reg.runtime.$k) {throw 'Invalid runtime scope'}}
    $b=$a.backlog
    if ($b.records -ne 98 -or $b.records -ne $backlog.sourceEntries.Count -or $b.packages -ne 14 -or $b.packages -ne $backlog.packages.Count -or $b.links -ne 111 -or $b.links -ne $roadmap.sourceLinks.Count -or $b.status -cne 'PLANNED' -or $b.execution -cne 'NOT_TESTED') {throw 'Invalid backlog scope'}
}
$a=Read-Json $path
Assert-Handoff $a
Write-Host '7 delivery obligations preserved, 2 reported manifest hashes, 8 reported verified payloads, OPEN08 scoped closure PASS'
foreach ($case in @('wrong baseline','changed manifest hash','fabricated local result','overstated OPEN08 closure','lost delivery item','changed owner','changed gate','fabricated runtime')) {
    $bad=Read-Json $path
    switch ($case) {
        'wrong baseline' {$bad.baselineCommit='wrong'}
        'changed manifest hash' {$bad.localEvidence.packages[0].manifestSha256='wrong'}
        'fabricated local result' {$bad.localEvidence.filesVerified=9}
        'overstated OPEN08 closure' {$bad.open08.status='FULLY_VERIFIED'}
        'lost delivery item' {$bad.deliveryItems=@($bad.deliveryItems | Select-Object -Skip 1)}
        'changed owner' {$bad.deliveryItems[0].owner=''}
        'changed gate' {$bad.deliveryItems[0].gate='waived'}
        'fabricated runtime' {$bad.runtime.pass=72}
    }
    $rejected=$false
    try {Assert-Handoff $bad} catch {
        if ($_.Exception.Message -cin @('Invalid header','Invalid local evidence','Invalid OPEN08 disposition','Invalid delivery set','Changed delivery obligation','Invalid runtime scope')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid handoff accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
Write-Host 'PHASE 01H.2 PASS - 7 open delivery obligations, 2 recorded manifest hashes, 8 reported payloads, 8 negative cases; final acceptance pending.'
