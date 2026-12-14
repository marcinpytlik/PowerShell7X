#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-Phase01E2.ps1')
$root=Split-Path -Parent $PSScriptRoot
$dir=Join-Path $root 'docs/cloud'
$az=Get-Content -LiteralPath (Join-Path $dir 'azure-audit.json') -Raw | ConvertFrom-Json -DateKind String
$ms=Get-Content -LiteralPath (Join-Path $dir 'm365-audit.json') -Raw | ConvertFrom-Json -DateKind String
$security=Get-Content -LiteralPath (Join-Path $root 'docs/security/security-backlog.json') -Raw | ConvertFrom-Json -DateKind String
$path=Join-Path $dir 'cloud-backlog.json'
$backlog=Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -DateKind String
$md=Get-Content -LiteralPath (Join-Path $dir 'CLOUD-BACKLOG.md') -Raw
function Assert-CloudBacklog($value) {
    if ($value.schemaVersion -ne 1 -or $value.scope -cne 'COURSE_CLOUD_MODERNIZATION_BACKLOG' -or $value.tasks.Count -ne 28) {throw 'Invalid header'}
    $ids=@{};$seen=@{};$perm=@{};$sec=@{}
    foreach ($t in $value.tasks) {
        if ($t.id -cnotmatch '^CBK(?:0[1-9]|1[0-9]|2[0-8])$' -or $ids.ContainsKey($t.id)) {throw 'Invalid task identity'}
        $ids.Add($t.id,$true)
        if ($t.status -cne 'PLANNED' -or $t.execution -cne 'NOT_TESTED' -or $t.gate -cne 'INSTRUCTOR_APPROVAL_BEFORE_STATE_CHANGE') {throw 'Invalid execution policy'}
        if ($t.module -ceq 'M09') {$source=$az;$cloudEnv='AZURE_LAB'} elseif ($t.module -ceq 'M10') {$source=$ms;$cloudEnv='M365_LAB'} else {throw 'Invalid finding mapping'}
        $f=@($source.findings | Where-Object id -CEQ $t.findingId)
        if ($f.Count -ne 1 -or $seen.ContainsKey($t.findingId) -or $t.priority -cne $f[0].priority -or $t.securityTask -cne $f[0].securityTask) {throw 'Invalid finding mapping'}
        $seen.Add($t.findingId,$true)
        if ($t.securityTask -cnotin @('SBK13','SBK14','SBK15','SBK16','SBK17') -or $t.securityTask -cnotin $security.tasks.id) {throw 'Invalid security mapping'}
        $sec[$t.securityTask]=$true
        if ($t.environment -cnotin @('LOCAL_FIXTURE',$cloudEnv) -or $t.targetPhases.Count -lt 1 -or @($t.targetPhases | Where-Object {$_ -cnotin @('03','04','05','08','10')}).Count -ne 0) {throw 'Invalid environment'}
        if ($t.permissionIds -isnot [array] -or @($t.permissionIds | Sort-Object -Unique).Count -ne $t.permissionIds.Count) {throw 'Invalid permission mapping'}
        if (($t.environment -ceq 'LOCAL_FIXTURE' -and $t.permissionIds.Count -ne 0) -or ($t.environment -cne 'LOCAL_FIXTURE' -and $t.permissionIds.Count -eq 0)) {throw 'Invalid permission mapping'}
        foreach ($id in $t.permissionIds) {
            if ($id -cnotin $source.permissions.id) {throw 'Invalid permission mapping'}
            $perm[$id]=$true
        }
        foreach ($field in @('title','prerequisites','costControl','acceptance','denial','cleanup','fallback')) {
            if ($t.$field -isnot [string] -or [string]::IsNullOrWhiteSpace($t.$field)) {throw 'Missing task content'}
        }
        if (-not $md.Contains("## $($t.id) "+[char]0x2014)) {throw 'Missing Markdown task'}
    }
    if ($seen.Count -ne 28 -or $perm.Count -ne 19 -or $sec.Count -ne 5 -or @($value.tasks | Where-Object priority -CEQ 'P1').Count -ne 25 -or @($value.tasks | Where-Object priority -CEQ 'P2').Count -ne 3) {throw 'Incomplete coverage'}
}
Assert-CloudBacklog $backlog
Write-Host '28 tasks, 28 findings, 19 permission candidates, 5 security tasks covered PASS'
foreach ($case in @('duplicate task','wrong priority','wrong security link','cross-workload permission','fabricated execution','missing denial','missing fallback','missing cost control')) {
    $bad=Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -DateKind String
    switch ($case) {
        'duplicate task' {$bad.tasks[1].id=$bad.tasks[0].id}
        'wrong priority' {$bad.tasks[0].priority='P2'}
        'wrong security link' {$bad.tasks[0].securityTask='SBK99'}
        'cross-workload permission' {$bad.tasks[2].permissionIds=@('MP01')}
        'fabricated execution' {$bad.tasks[0].execution='PASS'}
        'missing denial' {$bad.tasks[0].denial=''}
        'missing fallback' {$bad.tasks[0].fallback=''}
        'missing cost control' {$bad.tasks[0].costControl=''}
    }
    $rejected=$false
    try {Assert-CloudBacklog $bad} catch {
        if ($_.Exception.Message -cin @('Invalid task identity','Invalid finding mapping','Invalid security mapping','Invalid permission mapping','Invalid execution policy','Missing task content')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid backlog accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
$backlog.tasks | Group-Object environment | Select-Object Name,Count | Format-Table -AutoSize
Write-Host 'PHASE 01E.3 PASS - 28 planned tasks, 19 permission candidates, 5 security tasks, 8 negative cases; execution NOT_TESTED.'
