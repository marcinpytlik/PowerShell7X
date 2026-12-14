#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-Phase01G3.ps1')
$root=Split-Path -Parent $PSScriptRoot
function Read-Json([string]$relative) {Get-Content -LiteralPath (Join-Path $root $relative) -Raw | ConvertFrom-Json -DateKind String}
$path='docs/audit/final-evidence-register.json'
$commit='d61dc37f2fb35f68d7643c2ebd9fff1f3b9fc145'
$tree='ce1b7dda9716cb86461341b447c45418b8627706'
$actualTree=git -C $root rev-parse ($commit+'^{tree}')
if ($LASTEXITCODE -ne 0 -or $actualTree -cne $tree) {throw 'Baseline tree mismatch'}
$expected=[ordered]@{
    '01A'=@('PHASE-01A.md')
    '01B'=@('PHASE-01B.md')
    '01C'=@('PHASE-01C2D.md','PHASE-01C3I.md','PHASE-01C4F.md')
    '01D'=@('PHASE-01D.md')
    '01E'=@('PHASE-01E.md')
    '01F'=@('PHASE-01F.md')
    '01G'=@('PHASE-01G.md')
}
$blobs=@{}
foreach ($relative in @($expected.Values | ForEach-Object {$_} | ForEach-Object {'docs/acceptance/'+$_})+@('docs/modernization/delivery-roadmap.json','docs/compatibility/RUNTIME-COMPATIBILITY-REPORT.md')) {
    $blob=git -C $root rev-parse ($commit+':'+$relative)
    if ($LASTEXITCODE -ne 0) {throw 'Baseline blob unavailable'}
    $working=git -C $root hash-object "--path=$relative" -- (Join-Path $root $relative)
    if ($LASTEXITCODE -ne 0 -or $working -cne $blob) {throw "Working evidence differs: $relative"}
    $blobs[$relative]=$blob
}
$roadmap=Read-Json 'docs/modernization/delivery-roadmap.json'
$inv=Read-Json 'docs/audit/upstream-inventory.json'
function Assert-Register($a) {
    if ($a.schemaVersion -ne 1 -or $a.scope -cne 'CONSOLIDATED_AUDIT_EVIDENCE_AND_OPEN_ITEMS' -or $a.baselineCommit -cne $commit -or $a.baselineTree -cne $tree -or $a.upstreamCommit -cne $inv.upstream.commit -or $a.stages.Count -ne 7) {throw 'Invalid header'}
    $seen=@{}
    foreach ($s in $a.stages) {
        if ($s.id -cnotin $expected.Keys -or $seen.ContainsKey($s.id) -or $s.status -cne 'VERIFIED_REPORTED_LOCAL') {throw 'Invalid stage'}
        $seen[$s.id]=$true
        if ([string]::IsNullOrWhiteSpace($s.scope) -or [string]::IsNullOrWhiteSpace($s.summary) -or [string]::IsNullOrWhiteSpace($s.limit)) {throw 'Invalid stage'}
        $paths=@($expected[$s.id] | ForEach-Object {'docs/acceptance/'+$_} | Sort-Object)
        if (($paths -join '|') -cne ((@($s.sources.path | Sort-Object)) -join '|')) {throw 'Invalid evidence reference'}
        foreach ($ref in $s.sources) {if ($ref.blobSha -cne $blobs[$ref.path]) {throw 'Invalid evidence reference'}}
    }
    if ($a.roadmap.path -cne 'docs/modernization/delivery-roadmap.json' -or $a.roadmap.blobSha -cne $blobs[$a.roadmap.path] -or ($a.roadmap.reviewObligations | ConvertTo-Json -Depth 20 -Compress) -cne ($roadmap.reviewObligations | ConvertTo-Json -Depth 20 -Compress)) {throw 'Invalid review obligations'}
    $rt=$a.runtime
    if ($rt.path -cne 'docs/compatibility/RUNTIME-COMPATIBILITY-REPORT.md' -or $rt.blobSha -cne $blobs[$rt.path] -or $rt.cells -ne 72 -or $rt.pass -ne 54 -or $rt.blocked -ne 15 -or $rt.skipped -ne 3 -or $rt.scope -cne 'SELECTED_FIXTURES_ONLY') {throw 'Invalid runtime scope'}
    $pkg=@($a.localPackages | ForEach-Object {$_.phase+'|'+$_.path+'|'+$_.status})
    if (($pkg -join ';') -cne '01C.3i|artifacts/phase-01c3i/7cf1f7df-427b-43cd-a4bd-2831c11c0456|REPORTED_ACCEPTED_NOT_RECHECKED;01C.4f|artifacts/phase-01c4f/c764feb4-b09f-4c79-b65d-a521c35943eb|REPORTED_ACCEPTED_NOT_RECHECKED') {throw 'Invalid local evidence status'}
    $ids=@('REV01','REV02','REV03','OPEN04','OPEN05','OPEN06','OPEN07','OPEN08')
    if ($a.openItems.Count -ne 8 -or ((@($a.openItems.id | Sort-Object)) -join '|') -cne ((@($ids | Sort-Object)) -join '|')) {throw 'Invalid open items'}
    $targets=@{REV01='02';REV02='05';REV03='02';OPEN04='05';OPEN05='07';OPEN06='08';OPEN07='05';OPEN08='01H'}
    foreach ($o in $a.openItems) {
        if ($o.targetPhase -cne $targets[$o.id] -or $o.status -cne 'OPEN' -or $o.execution -cne 'NOT_TESTED') {throw 'Invalid open items'}
        foreach ($k in @('owner','title','observation','gate')) {if ([string]::IsNullOrWhiteSpace($o.$k)) {throw 'Invalid open items'}}
        $disposition=if ($o.id -ceq 'OPEN08') {'VERIFY_OR_EXPLICITLY_DEFER_AT_01H'} else {'PROPOSED_DEFER_TO_DELIVERY'}
        if ($o.disposition -cne $disposition) {throw 'Invalid open items'}
    }
}
$a=Read-Json $path
Assert-Register $a
Write-Host '7 stages, 9 pinned acceptance records, 8 open item groups, 3 historical reviews PASS'
foreach ($case in @('duplicate stage','changed evidence','lost review','fabricated runtime','fabricated local package','lost ownership')) {
    $bad=Read-Json $path
    switch ($case) {
        'duplicate stage' {$bad.stages[1]=$bad.stages[0]}
        'changed evidence' {$bad.stages[0].sources[0].blobSha='wrong'}
        'lost review' {$bad.roadmap.reviewObligations[0].count=0}
        'fabricated runtime' {$bad.runtime.pass=72}
        'fabricated local package' {$bad.localPackages[0].status='VERIFIED'}
        'lost ownership' {$bad.openItems[0].owner=''}
    }
    $rejected=$false
    try {Assert-Register $bad} catch {
        if ($_.Exception.Message -cin @('Invalid stage','Invalid evidence reference','Invalid review obligations','Invalid runtime scope','Invalid local evidence status','Invalid open items')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid evidence accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
Write-Host 'PHASE 01H.1 PASS - 7 stages, 9 acceptance records, 8 open item groups, 6 negative cases; local evidence recheck pending.'
