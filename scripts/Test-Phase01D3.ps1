#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
& (Join-Path $PSScriptRoot 'Test-Phase01D2.ps1')
$dir=Join-Path $root 'docs/security'
$audit=Get-Content -LiteralPath (Join-Path $dir 'security-audit.json') -Raw | ConvertFrom-Json -DateKind String
$baseline=Get-Content -LiteralPath (Join-Path $dir 'security-baseline.json') -Raw | ConvertFrom-Json -DateKind String
$path=Join-Path $dir 'security-backlog.json'
$backlog=Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -DateKind String
$md=Get-Content -LiteralPath (Join-Path $dir 'SECURITY-BACKLOG.md') -Raw
function Assert-Backlog($value) {
    if ($value.schemaVersion -ne 1 -or $value.scope -cne 'COURSE_MODERNIZATION_BACKLOG' -or $value.tasks.Count -ne 20) {throw 'Backlog header mismatch'}
    $ids=@{};$findings=@{};$standards=@{}
    foreach ($t in $value.tasks) {
        if ($t.id -cnotmatch '^SBK(?:0[1-9]|1[0-9]|20)$' -or $ids.ContainsKey($t.id)) {throw 'Invalid task identity'}
        $ids.Add($t.id,$true)
        if ($t.status -cne 'PLANNED' -or $t.execution -cne 'NOT_TESTED' -or $t.gate -cne 'INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE') {throw 'Invalid task execution policy'}
        $f=@($audit.findings | Where-Object id -CEQ $t.findingId)
        if ($f.Count -ne 1 -or $findings.ContainsKey($t.findingId) -or $t.module -cne $f[0].module -or $t.priority -cne $f[0].priority) {throw 'Invalid finding mapping'}
        $findings.Add($t.findingId,$true)
        $expected=@($baseline.standards | Where-Object {$t.findingId -cin $_.findings} | ForEach-Object {$_.id} | Sort-Object)
        if (($expected -join '|') -cne (@($t.standards | Sort-Object) -join '|')) {throw 'Invalid standard mapping'}
        foreach ($id in $t.standards) {$standards[$id]=$true}
        if ($t.environment -cnotin @('LOCAL_FIXTURE','WINDOWS_LAB','WINDOWS_AD_LAB','CLOUD_LAB') -or $t.targetPhases.Count -lt 1 -or @($t.targetPhases | Where-Object {$_ -cnotin @('01E','03','04','05','07','08')}).Count -ne 0) {throw 'Invalid delivery environment'}
        if ($t.environment -ceq 'CLOUD_LAB' -and '01E' -cnotin $t.targetPhases) {throw 'Missing cloud dependency'}
        foreach ($field in @('title','acceptance','cleanup')) {
            if ($t.$field -isnot [string] -or [string]::IsNullOrWhiteSpace($t.$field)) {throw 'Missing task content'}
        }
        if (-not $md.Contains("## $($t.id) "+[char]0x2014)) {throw 'Missing Markdown task'}
    }
    if ($findings.Count -ne 20 -or $standards.Count -ne 14 -or @($value.tasks | Where-Object priority -CEQ 'P1').Count -ne 18 -or @($value.tasks | Where-Object priority -CEQ 'P2').Count -ne 2) {throw 'Backlog coverage mismatch'}
}
Assert-Backlog $backlog
Write-Host '20 tasks, 20 findings, 14 standards, priority and delivery mapping PASS'
foreach ($case in @('duplicate task','wrong finding','wrong priority','wrong standard','fabricated execution','missing cleanup','missing cloud dependency')) {
    $bad=Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -DateKind String
    switch ($case) {
        'duplicate task' {$bad.tasks[1].id=$bad.tasks[0].id}
        'wrong finding' {$bad.tasks[0].findingId='SEC99'}
        'wrong priority' {$bad.tasks[0].priority='P2'}
        'wrong standard' {$bad.tasks[0].standards=@('SB01')}
        'fabricated execution' {$bad.tasks[0].execution='PASS'}
        'missing cleanup' {$bad.tasks[0].cleanup=''}
        'missing cloud dependency' {$t=@($bad.tasks | Where-Object environment -CEQ 'CLOUD_LAB')[0];$t.targetPhases=@('03','04')}
    }
    $rejected=$false
    try {Assert-Backlog $bad} catch {
        if ($_.Exception.Message -cin @('Invalid task identity','Invalid finding mapping','Invalid standard mapping','Invalid task execution policy','Missing task content','Missing cloud dependency')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid backlog accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
$backlog.tasks | Group-Object environment | Select-Object Name,Count | Format-Table -AutoSize
Write-Host 'PHASE 01D.3 PASS - 20 planned tasks, 20 findings, 14 standards, 7 negative cases; execution NOT_TESTED.'
