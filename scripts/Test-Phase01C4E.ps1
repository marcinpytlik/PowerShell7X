#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Windows51Path,[Parameter(Mandatory)][string]$Windows76Path,[Parameter(Mandatory)][string]$Linux76Path)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$planPath=Join-Path $root 'docs/compatibility/training-runtime-scenarios.json'
$bindingPath=Join-Path $root 'docs/compatibility/local-runtime-bindings.json'
$plan=Get-Content -LiteralPath $planPath -Raw | ConvertFrom-Json
$bindings=Get-Content -LiteralPath $bindingPath -Raw | ConvertFrom-Json
$paths=[ordered]@{WINPS51=$Windows51Path;PS76_WINDOWS=$Windows76Path;PS76_LINUX=$Linux76Path}
$runIds=@{}
function Assert-TrainingReport($report,[string]$profile) {
    if ($report.schemaVersion -ne 2 -or $report.mode -cne 'TRAINING_FIXTURE_RESULTS' -or $report.profileId -cne $profile -or $report.executionRequested -isnot [bool] -or -not $report.executionRequested -or $report.records.Count -ne 24) { throw 'Invalid training report header' }
    if ($report.planSha256 -cne (Get-FileHash -LiteralPath $planPath).Hash -or $report.bindingsSha256 -cne (Get-FileHash -LiteralPath $bindingPath).Hash -or $report.workerSha256 -cne (Get-FileHash -LiteralPath (Join-Path $PSScriptRoot 'Invoke-TrainingRuntimeWorker.ps1')).Hash) { throw 'Training input hash mismatch' }
    if (@($report.fixtureHashes.PSObject.Properties).Count -ne 18) { throw 'Fixture hash coverage mismatch' }
    foreach ($b in $bindings.bindings) {
        if ($null -eq $report.fixtureHashes.PSObject.Properties[$b.path] -or $report.fixtureHashes.PSObject.Properties[$b.path].Value -cne (Get-FileHash -LiteralPath (Join-Path $root $b.path)).Hash) { throw 'Fixture hash mismatch' }
    }
    $id=[guid]::Empty
    if (-not [guid]::TryParse($report.runId,[ref]$id) -or $id -eq [guid]::Empty) { throw 'Invalid run ID' }
    $seen=@{}
    foreach ($row in $report.records) {
        $s=@($plan.scenarios | Where-Object id -CEQ $row.scenarioId)
        if ($s.Count -ne 1 -or $seen.ContainsKey($row.scenarioId) -or $row.profileId -cne $profile -or $row.assertionId -cne $s[0].assertionId) { throw 'Training record identity mismatch' }
        $seen.Add($row.scenarioId,$true)
        if ($s[0].route -ceq 'LOCAL') {
            if ($row.status -cne 'PASS' -or $row.reason -cne 'ASSERTION_AND_CLEANUP_PASS' -or $null -eq $row.engine -or $row.durationMs -le 0 -or $row.durationMs -gt 35000) { throw 'Local assertion not established' }
            $v=[version]$row.engine.version
            $valid=if ($profile -ceq 'WINPS51') {$v.Major -eq 5 -and $v.Minor -eq 1 -and $row.engine.edition -ceq 'Desktop' -and $row.engine.os -ceq 'Windows'} else {$v.Major -eq 7 -and $v.Minor -eq 6 -and $row.engine.edition -ceq 'Core' -and $row.engine.os -ceq $(if ($profile -ceq 'PS76_LINUX') {'Linux'} else {'Windows'})}
            if (-not $valid -or $row.engine.bits -ne 64) { throw 'Worker engine mismatch' }
        } else {
            $expected=if ($profile -cin $s[0].profiles) {'BLOCKED'} else {'SKIPPED'}
            $reason=if ($expected -ceq 'BLOCKED') {'PLATFORM_LAB_REQUIRES_REVIEW'} else {'PROFILE_NOT_PLANNED'}
            if ($row.status -cne $expected -or $row.reason -cne $reason -or $row.durationMs -ne 0 -or $null -ne $row.engine) { throw 'Lab scenario policy mismatch' }
        }
    }
    if (@($report.records | Where-Object status -CEQ 'PASS').Count -ne 18) { throw 'Local coverage mismatch' }
    return $true
}
$summary=@(foreach ($profile in $paths.Keys) {
    $dir=$paths[$profile]
    $report=Get-Content -LiteralPath (Join-Path $dir 'training-results.json') -Raw | ConvertFrom-Json
    $null=Assert-TrainingReport $report $profile
    $runIds.Add($report.runId,$true)
    $csv=@(Import-Csv -LiteralPath (Join-Path $dir 'training-results.csv'))
    if ($csv.Count -ne 24) { throw 'Training CSV count mismatch' }
    for ($i=0;$i -lt 24;$i++) {
        $row=$report.records[$i];$line=$csv[$i]
        foreach ($field in @('scenarioId','profileId','assertionId','status','reason','durationMs')) {
            if ([string]$row.$field -cne [string]$line.$field) { throw 'Training CSV mismatch' }
        }
        foreach ($field in @('version','edition','os','bits')) {
            $column='engine'+$field.Substring(0,1).ToUpperInvariant()+$field.Substring(1)
            if ($field -eq 'os') {$column='engineOS'}
            $value=if ($row.engine) {[string]$row.engine.$field} else {''}
            if ([string]$line.$column -cne $value) { throw 'Training CSV engine mismatch' }
        }
    }
    Write-Host "$profile report and CSV PASS"
    [pscustomobject]@{Profile=$profile;Versions=(@($report.records | Where-Object status -CEQ 'PASS' | ForEach-Object {$_.engine.version} | Sort-Object -Unique) -join ',');PASS=18;BLOCKED=@($report.records | Where-Object status -CEQ 'BLOCKED').Count;SKIPPED=@($report.records | Where-Object status -CEQ 'SKIPPED').Count}
})
$baseline=Join-Path $Windows76Path 'training-results.json'
foreach ($case in @('wrong profile','wrong engine','fabricated lab pass','duplicate scenario','wrong fixture hash')) {
    $bad=Get-Content -LiteralPath $baseline -Raw | ConvertFrom-Json
    switch ($case) {
        'wrong profile' {$bad.profileId='WINPS51'}
        'wrong engine' {$bad.records[0].engine.version='5.1.0'}
        'fabricated lab pass' {($bad.records | Where-Object scenarioId -CEQ 'RT17').status='PASS'}
        'duplicate scenario' {$bad.records[1].scenarioId=$bad.records[0].scenarioId}
        'wrong fixture hash' {$property=@($bad.fixtureHashes.PSObject.Properties)[0];$property.Value='invalid'}
    }
    $rejected=$false
    try { $null=Assert-TrainingReport $bad 'PS76_WINDOWS' } catch {
        if ($_.Exception.Message -cin @('Invalid training report header','Worker engine mismatch','Lab scenario policy mismatch','Training record identity mismatch','Fixture hash mismatch')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) { throw "Invalid report accepted: $case" }
    Write-Host "Rejected: $case PASS"
}
$summary | Format-Table -AutoSize
Write-Host 'PHASE 01C.4e PASS - 54 local assertions, 18 deferred profile cells, 5 negative cases.'
