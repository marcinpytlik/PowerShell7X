#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-Phase01E3.ps1')
$root=Split-Path -Parent $PSScriptRoot
function Read-Json([string]$relative) { Get-Content -LiteralPath (Join-Path $root $relative) -Raw | ConvertFrom-Json -DateKind String }
$inventory=Read-Json 'docs/audit/upstream-inventory.json'
$security=Read-Json 'docs/security/security-backlog.json'
$cloud=Read-Json 'docs/cloud/cloud-backlog.json'
$path='docs/laboratory/upstream-lab-audit.json'
$audit=Read-Json $path
$expected=@{L01=60;L02=60;L03A=60;L03B=60;L04=30;L05=45;L06=45;L07=150;L08=60;L09=60;L10=60;L11=15}
function Assert-LabAudit($a) {
    if ($a.schemaVersion -ne 1 -or $a.scope -cne 'STATIC_UPSTREAM_LAB_REQUIREMENTS' -or $a.upstreamCommit -cne $inventory.upstream.commit -or $a.labs.Count -ne 12 -or $a.unknowns.Count -lt 1) {throw 'Invalid header'}
    $ids=@{};$paths=@{};$modules=@{};$sec=@{};$cl=@{}
    foreach ($l in $a.labs) {
        if (-not $expected.ContainsKey($l.id) -or $ids.ContainsKey($l.id) -or $l.minutes -ne $expected[$l.id] -or $l.module -cne ('M'+$l.id.Substring(1,2))) {throw 'Invalid lab identity or duration'}
        $ids[$l.id]=$true;$modules[$l.module]=$true
        if ($l.status -cne 'AUDITED_STATIC' -or $l.execution -cne 'NOT_TESTED') {throw 'Invalid execution status'}
        if ($l.sources.Count -ne 2 -or @($l.sources.kind | Sort-Object -Unique).Count -ne 2) {throw 'Invalid source'}
        foreach ($s in $l.sources) {
            $match=@($inventory.files | Where-Object {$_.module -ceq $l.module -and $_.path -ceq $s.path -and $_.blobSha -ceq $s.blobSha -and $_.kind -ceq $s.kind})
            if ($match.Count -ne 1 -or $paths.ContainsKey($s.path) -or $s.kind -cnotin @('lab','answer-key')) {throw 'Invalid source'}
            $paths[$s.path]=$true
            if ($l.module -ceq 'M03' -and $s.path -cnotmatch ($l.id.Substring(1)+'_')) {throw 'Invalid source'}
        }
        if ($l.evidence.Count -lt 2 -or $l.hosts.Count -lt 2 -or $l.dependencies.Count -lt 1 -or [string]::IsNullOrWhiteSpace($l.risk)) {throw 'Missing lab content'}
        foreach ($e in $l.evidence) {if ($e.path -cnotin $l.sources.path -or $e.line -lt 1) {throw 'Invalid evidence'}}
        if (@($l.hosts | Where-Object {$_ -cnotin @('DC1','SVR1','CL1')}).Count -ne 0 -or @($l.hosts | Sort-Object -Unique).Count -ne $l.hosts.Count) {throw 'Invalid hosts'}
        $sExpected=@($security.tasks | Where-Object module -CEQ $l.module | ForEach-Object id | Sort-Object)
        $cExpected=@($cloud.tasks | Where-Object module -CEQ $l.module | ForEach-Object id | Sort-Object)
        if (($sExpected -join ',') -cne (($l.securityTasks | Sort-Object) -join ',') -or ($cExpected -join ',') -cne (($l.cloudTasks | Sort-Object) -join ',')) {throw 'Invalid backlog mapping'}
        foreach ($id in $l.securityTasks) {$sec[$id]=$true}
        foreach ($id in $l.cloudTasks) {$cl[$id]=$true}
        $delivery=if ($l.module -cin @('M09','M10')) {'OPTIONAL_LIVE_CLOUD_WITH_OFFLINE_ALTERNATIVE'} else {'CORE_WITH_SCOPED_LAB_OR_FIXTURE'}
        if ($l.deliveryProposal -cne $delivery) {throw 'Invalid delivery proposal'}
    }
    if ($paths.Count -ne 24 -or $modules.Count -ne 11 -or $sec.Count -ne 20 -or $cl.Count -ne 28) {throw 'Incomplete coverage'}
}
Assert-LabAudit $audit
foreach ($case in @('duplicate lab','wrong duration','wrong source','fabricated execution','missing dependency','missing backlog link')) {
    $bad=Read-Json $path
    switch ($case) {
        'duplicate lab' {$bad.labs[1].id=$bad.labs[0].id}
        'wrong duration' {$bad.labs[0].minutes=1}
        'wrong source' {$bad.labs[0].sources[0].blobSha='wrong'}
        'fabricated execution' {$bad.labs[0].execution='PASS'}
        'missing dependency' {$bad.labs[0].dependencies=@()}
        'missing backlog link' {$bad.labs[8].securityTasks=@()}
    }
    $rejected=$false
    try {Assert-LabAudit $bad} catch {
        if ($_.Exception.Message -cin @('Invalid lab identity or duration','Invalid source','Invalid execution status','Missing lab content','Invalid backlog mapping')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid audit accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
$minutes=($audit.labs | Measure-Object minutes -Sum).Sum
Write-Host "PHASE 01F.1 PASS - 24 sources, 12 labs, 11 modules, $minutes source minutes, 20 security tasks, 28 cloud tasks, 6 negative cases; execution NOT_TESTED."
