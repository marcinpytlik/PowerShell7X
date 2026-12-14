#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][string]$AcceptancePath,[string]$MatrixPath)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/RuntimeSafety.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/EvidencePackage.psm1') -Force
$policyPath=Join-Path $root 'docs/compatibility/runtime-safety-rules.json'
$policy=Read-EvidenceJson $policyPath
$index=New-RuntimeSafetyIndex $policy
$fixture=[pscustomobject]@{key='fixture';canonicalName='fixture';effectiveName='Get-UnknownFixture';classification='COMMAND_CANDIDATE';route='COMPATIBILITY_CANDIDATE';runtime='NOT_TESTED';securityFlags=@();moduleHints=@();sourceModules=@()}
$cases=@(
    @{name='Get-UnknownFixture';risk='SX';flags=@()}
    @{name='Get-Process';risk='S1';flags=@()}
    @{name='New-Item';risk='S2';flags=@()}
    @{name='Set-Service';risk='S3';flags=@()}
    @{name='Invoke-Expression';risk='S4';flags=@('DYNAMIC_CODE_REVIEW')}
    @{name='Get-AzVM';risk='S5';flags=@()}
    @{name='Invoke-Command';risk='S6';flags=@('REMOTE_EXECUTION_REVIEW')}
    @{name='Remove-AzResourceGroup';risk='S7';flags=@('DESTRUCTIVE_OPERATION_REVIEW')}
    @{name='Get-Date';risk='SX';flags=@('UNRECOGNIZED_FLAG')}
    @{name='New-TimeSpan';risk='S0';flags=@()}
    @{name='Get-Date';risk='S7';flags=@('DESTRUCTIVE_OPERATION_REVIEW')}
)
foreach ($case in $cases) {
    $fixture.effectiveName=$case.name; $fixture.securityFlags=$case.flags
    $row=Get-RuntimeSafetyClassification $fixture $index
    if ($row.riskClass -cne $case.risk -or $row.approval -cne 'DENIED' -or $row.execution -cne 'NOT_TESTED') { throw "Safety fixture failed: $($case.name)" }
}
$fixture.effectiveName='Get-Date';$fixture.securityFlags=@();$fixture.classification='SCRIPT'
if ((Get-RuntimeSafetyClassification $fixture $index).riskClass -cne 'SX') { throw 'Script safety fixture failed' }
Write-Host '12 safety fixtures PASS'
foreach ($case in @('policy allow','duplicate rule','unknown category')) {
    $bad=Read-EvidenceJson $policyPath
    switch ($case) {
        'policy allow' {$bad.executionPolicy='ALLOW'}
        'duplicate rule' {$bad.rules+=@($bad.rules[0])}
        'unknown category' {$bad.rules[0].category='INVALID'}
    }
    $rejected=$false
    try { $null=New-RuntimeSafetyIndex $bad } catch { if ($_.Exception.Message -cin @('Invalid safety policy','Invalid or duplicate safety rule')) {$rejected=$true} else {throw} }
    if (-not $rejected) { throw "Safety negative case accepted: $case" }
    Write-Host "Rejected: $case PASS"
}
if (-not $MatrixPath) { $MatrixPath=Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
$temp=Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-'+[guid]::NewGuid())
$null=New-Item -ItemType Directory -Path $temp
try {
    foreach ($i in 1..2) { & (Join-Path $PSScriptRoot 'New-RuntimeSafetyCatalog.ps1') -AcceptancePath $AcceptancePath -MatrixPath $MatrixPath -OutputRoot $temp }
    $dirs=@(Get-ChildItem -LiteralPath $temp -Directory)
    if ($dirs.Count -ne 2) { throw 'Safety output coverage mismatch' }
    foreach ($name in @('runtime-safety-catalog.json','runtime-safety-catalog.csv','runtime-safety-summary.csv')) {
        if ((Get-FileHash -LiteralPath (Join-Path $dirs[0].FullName $name)).Hash -cne (Get-FileHash -LiteralPath (Join-Path $dirs[1].FullName $name)).Hash) { throw "Safety output not deterministic: $name" }
    }
    $result=Read-EvidenceJson (Join-Path $dirs[0].FullName 'runtime-safety-catalog.json')
    $matrix=Read-EvidenceJson $MatrixPath
    $source=@{}; foreach ($c in @($matrix.sourceCatalog | Where-Object route -CEQ 'COMPATIBILITY_CANDIDATE')) { $source.Add($c.key,$c) }
    $seen=@{}
    foreach ($row in $result.commands) {
        if ($seen.ContainsKey($row.key) -or -not $source.ContainsKey($row.key) -or $row.effectiveName -cne $source[$row.key].effectiveName -or ($row.securityFlags -join '|') -cne ($source[$row.key].securityFlags -join '|') -or $row.approval -cne 'DENIED' -or $row.execution -cne 'NOT_TESTED' -or -not $row.scenarioReviewRequired) { throw 'Safety output identity or policy mismatch' }
        $seen.Add($row.key,$true)
    }
    if ($seen.Count -ne 188 -or $result.contextReview.Count -ne 41 -or @($result.commands | Where-Object {$_.securityFlags.Count -gt 0}).Count -ne 9) { throw 'Safety output coverage mismatch' }
    Write-Host 'Deterministic JSON and CSV, source identity, 9 flagged candidates and default deny PASS'
} finally { Remove-Item -LiteralPath $temp -Recurse -Force }
Write-Host 'PHASE 01C.4b PASS - 188 candidates, 188 denied, 12 fixtures, 3 negative cases; execution NOT_TESTED.'
