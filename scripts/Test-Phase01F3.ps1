#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-Phase01F2.ps1')
$root=Split-Path -Parent $PSScriptRoot
function Read-LabJson([string]$relative) {Get-Content -LiteralPath (Join-Path $root $relative) -Raw | ConvertFrom-Json -DateKind String}
$design=Read-LabJson 'docs/laboratory/lab-profiles.json'
$security=Read-LabJson 'docs/security/security-backlog.json'
$cloud=Read-LabJson 'docs/cloud/cloud-backlog.json'
$path='docs/laboratory/lab-backlog.json'
$backlog=Read-LabJson $path
$md=Get-Content -LiteralPath (Join-Path $root 'docs/laboratory/LAB-BACKLOG.md') -Raw
function Assert-LabBacklog($a) {
    if ($a.schemaVersion -ne 1 -or $a.scope -cne 'LABORATORY_IMPLEMENTATION_BACKLOG' -or $a.tasks.Count -ne 16) {throw 'Invalid header'}
    $ids=@{};$profiles=@{};$labs=@{};$sec=@{};$cl=@{}
    foreach ($t in $a.tasks) {
        if ($t.id -cnotmatch '^LBK(?:0[1-9]|1[0-6])$' -or $ids.ContainsKey($t.id)) {throw 'Invalid task identity'}
        $ids[$t.id]=$t
        if ($t.priority -cnotin @('P1','P2') -or $t.owner -cne 'Instructor' -or $t.targetPhase -cne '05' -or $t.deliveryGate -cne 'SELECTED_PROFILE_AND_INSTRUCTOR_APPROVAL' -or $t.status -cne 'PLANNED' -or $t.execution -cne 'NOT_TESTED') {throw 'Invalid execution policy'}
        foreach ($k in @('title','acceptance','cleanup','fallback')) {
            if ($t.$k -isnot [string] -or [string]::IsNullOrWhiteSpace($t.$k)) {throw 'Missing task content'}
        }
        foreach ($k in @('profiles','labIds','dependsOn','securityTasks','cloudTasks')) {
            if ($t.$k -isnot [array] -or @($t.$k | Sort-Object -Unique).Count -ne $t.$k.Count) {throw 'Invalid reference list'}
        }
        if ($t.profiles.Count -eq 0) {throw 'Invalid profile reference'}
        foreach ($id in $t.profiles) {
            if ($id -cnotin $design.profiles.id) {throw 'Invalid profile reference'}
            $profiles[$id]=$true
        }
        if ($t.id -cin @('LBK12','LBK13')) {
            if ($t.labIds.Count -ne 0 -or $t.profiles.Count -ne 1 -or $t.profiles[0] -cne 'LAB-CROSSPLATFORM') {throw 'Invalid extension mapping'}
        } elseif ($t.labIds.Count -eq 0) {throw 'Invalid lab reference'}
        foreach ($id in $t.labIds) {
            if ($id -cnotin $design.mappings.labId) {throw 'Invalid lab reference'}
            $labs[$id]=$true
        }
        foreach ($id in $t.securityTasks) {
            if ($id -cnotin $security.tasks.id) {throw 'Invalid backlog reference'}
            $sec[$id]=$true
        }
        foreach ($id in $t.cloudTasks) {
            if ($id -cnotin $cloud.tasks.id -or 'LAB-CLOUD' -cnotin $t.profiles) {throw 'Invalid backlog reference'}
            $cl[$id]=$true
        }
        if (-not $md.Contains("## $($t.id) "+[char]0x2014)) {throw 'Missing Markdown task'}
    }
    # Topological elimination: no unknown, self or cyclic prerequisites.
    foreach ($t in $a.tasks) {
        foreach ($id in $t.dependsOn) {
            if (-not $ids.ContainsKey($id) -or $id -ceq $t.id) {throw 'Invalid prerequisite'}
        }
    }
    $done=@{}
    while ($done.Count -lt $ids.Count) {
        $before=$done.Count
        foreach ($t in $a.tasks) {
            if (-not $done.ContainsKey($t.id) -and @($t.dependsOn | Where-Object {-not $done.ContainsKey($_)}).Count -eq 0) {$done[$t.id]=$true}
        }
        if ($done.Count -eq $before) {throw 'Cyclic prerequisite'}
    }
    if ($profiles.Count -ne 4 -or $labs.Count -ne 12 -or $sec.Count -ne 20 -or $cl.Count -ne 28 -or @($a.tasks | Where-Object priority -CEQ 'P1').Count -ne 14) {throw 'Incomplete coverage'}
}
Assert-LabBacklog $backlog
Write-Host '16 tasks, 4 profiles, 12 labs, 20 security tasks, 28 cloud tasks covered; acyclic prerequisites PASS'
foreach ($case in @('duplicate task','unknown profile','unknown backlog reference','cyclic prerequisite','fabricated execution','missing cleanup','missing fallback','missing approval gate')) {
    $bad=Read-LabJson $path
    switch ($case) {
        'duplicate task' {$bad.tasks[1].id=$bad.tasks[0].id}
        'unknown profile' {$bad.tasks[0].profiles=@('LAB-UNKNOWN')}
        'unknown backlog reference' {$bad.tasks[0].securityTasks=@('SBK99')}
        'cyclic prerequisite' {$bad.tasks[0].dependsOn=@('LBK02')}
        'fabricated execution' {$bad.tasks[0].execution='PASS'}
        'missing cleanup' {$bad.tasks[0].cleanup=''}
        'missing fallback' {$bad.tasks[0].fallback=''}
        'missing approval gate' {$bad.tasks[0].deliveryGate='NONE'}
    }
    $rejected=$false
    try {Assert-LabBacklog $bad} catch {
        if ($_.Exception.Message -cin @('Invalid task identity','Invalid profile reference','Invalid backlog reference','Cyclic prerequisite','Invalid execution policy','Missing task content')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid backlog accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
$backlog.tasks | Group-Object priority | Select-Object Name,Count | Format-Table -AutoSize
Write-Host 'PHASE 01F.3 PASS - 16 planned tasks, 4 profiles, 12 labs, 20 security tasks, 28 cloud tasks, 8 negative cases; execution NOT_TESTED.'
