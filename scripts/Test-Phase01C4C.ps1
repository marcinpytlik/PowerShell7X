#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][string]$AcceptancePath,[Parameter(Mandatory)][string]$SafetyPath,[string]$MatrixPath)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/EvidencePackage.psm1') -Force
if (-not $MatrixPath) { $MatrixPath=Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
$registryPath=Join-Path $root 'docs/compatibility/training-runtime-scenarios.json'
$catalogPath=Join-Path $SafetyPath 'runtime-safety-catalog.json'
$before=(Get-FileHash -LiteralPath $catalogPath).Hash
$registryHash=(Get-FileHash -LiteralPath $registryPath).Hash
# Regenerate the accepted safety catalog and compare all three outputs, without executing candidates.
$temp=Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-'+[guid]::NewGuid())
$null=New-Item -ItemType Directory -Path $temp
try {
    & (Join-Path $PSScriptRoot 'New-RuntimeSafetyCatalog.ps1') -AcceptancePath $AcceptancePath -MatrixPath $MatrixPath -OutputRoot $temp
    $dirs=@(Get-ChildItem -LiteralPath $temp -Directory)
    if ($dirs.Count -ne 1) { throw 'Unexpected regenerated catalog count' }
    foreach ($name in @('runtime-safety-catalog.json','runtime-safety-catalog.csv','runtime-safety-summary.csv')) {
        if ((Get-FileHash -LiteralPath (Join-Path $SafetyPath $name)).Hash -cne (Get-FileHash -LiteralPath (Join-Path $dirs[0].FullName $name)).Hash) { throw "Safety catalog mismatch: $name" }
    }
} finally { Remove-Item -LiteralPath $temp -Recurse -Force }
Write-Host 'Accepted safety catalog regeneration PASS'
$safety=Read-EvidenceJson $catalogPath
$index=@{}; foreach ($row in $safety.commands) { $index.Add($row.key,$row) }
function Assert-TrainingPlan($Plan) {
    if ($Plan.schemaVersion -ne 1 -or $Plan.mode -cne 'TRAINING_PLAN_ONLY' -or $Plan.executionPolicy -cne 'DENY_ALL' -or $Plan.scenarios.Count -ne 24) { throw 'Invalid training plan' }
    $ids=@{}
    $profiles=@('WINPS51','PS76_WINDOWS','PS76_LINUX')
    foreach ($s in $Plan.scenarios) {
        $fields=@('id','title','sourceKey','trainingModule','route','profiles','fixture','assertionId','expected','timeoutSeconds','approval','execution','network')
        if (@($s.PSObject.Properties).Count -ne $fields.Count) { throw 'Unexpected scenario fields' }
        foreach ($field in $fields) { if ($null -eq $s.PSObject.Properties[$field]) { throw 'Missing scenario field' } }
        if ($s.id -cnotmatch '^RT(?:0[1-9]|1[0-9]|2[0-4])$' -or $ids.ContainsKey($s.id)) { throw 'Invalid scenario identity' }
        $ids.Add($s.id,$true)
        if ($s.approval -cne 'DENIED' -or $s.execution -cne 'NOT_TESTED' -or $s.network -cne 'DENIED') { throw 'Scenario approval forbidden' }
        if ($s.route -cnotin @('LOCAL','PLATFORM_LAB') -or $s.trainingModule -cnotmatch '^M(?:0[1-9]|1[01])$' -or $s.timeoutSeconds -isnot [ValueType] -or $s.timeoutSeconds -lt 1 -or $s.timeoutSeconds -gt 60) { throw 'Invalid scenario route or limit' }
        if (@($s.profiles).Count -lt 1 -or @($s.profiles | Where-Object {$_ -cnotin $profiles}).Count -gt 0 -or @($s.profiles | Sort-Object -Unique).Count -ne @($s.profiles).Count) { throw 'Invalid scenario profiles' }
        foreach ($field in @('title','fixture','assertionId','expected')) { if ([string]::IsNullOrWhiteSpace($s.$field)) { throw 'Missing scenario specification' } }
        if ($null -ne $s.sourceKey -and (-not $index.ContainsKey($s.sourceKey) -or $index[$s.sourceKey].approval -cne 'DENIED')) { throw 'Unknown scenario source identity' }
        if ($s.route -ceq 'LOCAL' -and $null -ne $s.sourceKey -and $index[$s.sourceKey].riskClass -cnotin @('S0','S1','S2')) { throw 'Local scenario requires risk review' }
    }
    return $true
}
$plan=Read-EvidenceJson $registryPath
$null=Assert-TrainingPlan $plan
Write-Host '24 training scenarios, source links and default deny PASS'
$cases=[ordered]@{
    'execution approval'={param($p) $p.scenarios[0].approval='APPROVED'}
    'network enabled'={param($p) $p.scenarios[0].network='ALLOWED'}
    'unknown source'={param($p) $p.scenarios[0].sourceKey='unknown-fixture'}
    'duplicate ID'={param($p) $p.scenarios[1].id=$p.scenarios[0].id}
    'invalid profile'={param($p) $p.scenarios[0].profiles=@('OTHER')}
    'excessive timeout'={param($p) $p.scenarios[0].timeoutSeconds=999}
    'arbitrary script field'={param($p) $p.scenarios[0] | Add-Member -NotePropertyName script -NotePropertyValue 'arbitrary'}
    'fabricated execution'={param($p) $p.scenarios[0].execution='PASS'}
}
foreach ($label in $cases.Keys) {
    $p=Read-EvidenceJson $registryPath
    & $cases[$label] $p
    $rejected=$false
    try { $null=Assert-TrainingPlan $p } catch { if ($_.Exception.Message -cin @('Scenario approval forbidden','Unknown scenario source identity','Invalid scenario identity','Invalid scenario profiles','Invalid scenario route or limit','Unexpected scenario fields')) {$rejected=$true} else {throw} }
    if (-not $rejected) { throw "Training negative case accepted: $label" }
    Write-Host "Rejected: $label PASS"
}
if ((Get-FileHash -LiteralPath $catalogPath).Hash -cne $before -or (Get-FileHash -LiteralPath $registryPath).Hash -cne $registryHash) { throw 'Training plan inputs changed' }
$plan.scenarios | Group-Object route | Select-Object Name,Count | Format-Table -AutoSize
Write-Host 'PHASE 01C.4c PASS - 24 training scenarios, 8 negative cases, execution NOT_TESTED.'
