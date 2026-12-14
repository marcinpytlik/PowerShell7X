#Requires -Version 7.6
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Windows51Path,
    [Parameter(Mandatory)][string]$Windows76Path,
    [Parameter(Mandatory)][string]$Linux76Path,
    [string]$OutputRoot
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$paths=[ordered]@{WINPS51=$Windows51Path;PS76_WINDOWS=$Windows76Path;PS76_LINUX=$Linux76Path}
$planPath=Join-Path $root 'docs/compatibility/training-runtime-scenarios.json'
$plan=Get-Content -LiteralPath $planPath -Raw -Encoding UTF8 | ConvertFrom-Json -DateKind String
$inputs=[ordered]@{}
foreach ($profile in $paths.Keys) {
    $names=@('training-results.json','training-results.csv')
    if ($profile -ceq 'PS76_LINUX') {$names+=@('container-summary.json')}
    foreach ($name in $names) {
        $path=Join-Path $paths[$profile] $name
        $inputs.Add("$profile/$name",[pscustomobject]@{path=$path;sha256=(Get-FileHash -LiteralPath $path).Hash;bytes=(Get-Item -LiteralPath $path).Length})
    }
}
# Reuse the already verified scenario-level gate; no runtime execution.
& (Join-Path $PSScriptRoot 'Test-Phase01C4E.ps1') -Windows51Path $Windows51Path -Windows76Path $Windows76Path -Linux76Path $Linux76Path
$linux=Get-Content -LiteralPath $inputs['PS76_LINUX/container-summary.json'].path -Raw | ConvertFrom-Json -DateKind String
$image='sha256:aff8e56307cc2389d1b07d60a2d9512402361d445be6e24630e1edf89ae50bcd'
if ($linux.imageReference -cne ('mcr.microsoft.com/dotnet/sdk@'+$image) -or $linux.imageId -cne $image -or $linux.containerId -cnotmatch '^[0-9a-f]{64}$' -or $linux.network -cne 'none' -or $linux.readOnlyRoot -isnot [bool] -or -not $linux.readOnlyRoot -or $linux.readOnlyInput -isnot [bool] -or -not $linux.readOnlyInput -or $linux.platform -cne 'linux/amd64') { throw 'Linux container metadata mismatch' }
Write-Host 'Recorded Linux container metadata PASS'
$reports=@{}
$provenance=@(foreach ($profile in $paths.Keys) {
    $report=Get-Content -LiteralPath $inputs["$profile/training-results.json"].path -Raw | ConvertFrom-Json -DateKind String
    $reports.Add($profile,$report)
    [pscustomobject][ordered]@{profileId=$profile;runId=$report.runId;reportSha256=$inputs["$profile/training-results.json"].sha256;csvSha256=$inputs["$profile/training-results.csv"].sha256;versions=@($report.records | Where-Object status -CEQ 'PASS' | ForEach-Object {$_.engine.version} | Sort-Object -Unique)}
})
$rows=@(foreach ($s in $plan.scenarios) {
    foreach ($profile in $paths.Keys) {
        $record=@($reports[$profile].records | Where-Object scenarioId -CEQ $s.id)[0]
        [pscustomobject][ordered]@{scenarioId=$s.id;title=$s.title;trainingModule=$s.trainingModule;sourceKey=$s.sourceKey;route=$s.route;profileId=$profile;assertionId=$record.assertionId;status=$record.status;reason=$record.reason;durationMs=$record.durationMs;engine=$record.engine;runId=$reports[$profile].runId}
    }
})
$stats=[ordered]@{scenarios=24;profiles=3;cells=$rows.Count;pass=@($rows | Where-Object status -CEQ 'PASS').Count;blocked=@($rows | Where-Object status -CEQ 'BLOCKED').Count;skipped=@($rows | Where-Object status -CEQ 'SKIPPED').Count}
if ($stats.cells -ne 72 -or $stats.pass -ne 54 -or $stats.blocked -ne 15 -or $stats.skipped -ne 3) { throw 'Final coverage mismatch' }
$result=[ordered]@{schemaVersion=1;mode='TRAINING_RUNTIME_ACCEPTANCE';scope='SELECTED_LOCAL_FIXTURES_ONLY';status='PASS';statistics=$stats;planSha256=(Get-FileHash -LiteralPath $planPath).Hash;provenance=$provenance;containerMetadataSha256=$inputs['PS76_LINUX/container-summary.json'].sha256;records=$rows}
function Assert-Matrix($actual) {
    if (($actual | ConvertTo-Json -Depth 20 -Compress) -cne ($result | ConvertTo-Json -Depth 20 -Compress)) { throw 'Final matrix mismatch' }
}
function Assert-Manifest([string]$dir,$manifest) {
    $expected=@('RUNTIME-COMPATIBILITY-REPORT.md','runtime-compatibility-matrix.csv','runtime-compatibility-matrix.json')
    if ($manifest.schemaVersion -ne 1 -or $manifest.phase -cne '01C.4f' -or $manifest.files.Count -ne 3) { throw 'Final manifest mismatch' }
    $seen=@{}
    foreach ($entry in $manifest.files) {
        if ($entry.name -cnotin $expected -or $seen.ContainsKey($entry.name)) { throw 'Final manifest mismatch' }
        $seen.Add($entry.name,$true)
        $path=Join-Path $dir $entry.name
        if ((Get-FileHash -LiteralPath $path).Hash -cne $entry.sha256 -or (Get-Item -LiteralPath $path).Length -ne $entry.bytes) { throw 'Final payload integrity mismatch' }
    }
    if ($manifest.inputs.Count -ne $inputs.Count) { throw 'Final input manifest mismatch' }
    $seen=@{}
    foreach ($entry in $manifest.inputs) {
        if (-not $inputs.Contains($entry.name) -or $seen.ContainsKey($entry.name) -or $entry.sha256 -cne $inputs[$entry.name].sha256 -or $entry.bytes -ne $inputs[$entry.name].bytes) { throw 'Final input manifest mismatch' }
        $seen.Add($entry.name,$true)
    }
}
if (-not $OutputRoot) {$OutputRoot=Join-Path $root 'artifacts/phase-01c4f'}
$out=Join-Path ($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputRoot)) ([guid]::NewGuid().ToString())
$null=New-Item -ItemType Directory -Path $out
$json=Join-Path $out 'runtime-compatibility-matrix.json'
$csv=Join-Path $out 'runtime-compatibility-matrix.csv'
$md=Join-Path $out 'RUNTIME-COMPATIBILITY-REPORT.md'
$manifestPath=Join-Path $out 'runtime-acceptance-manifest.json'
$result | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $json -Encoding utf8
# CSV has no null type. Project every field explicitly to a scalar string.
function ConvertTo-CsvScalar($value) {
    if ($null -eq $value) { return '' }
    if ($value -is [string]) { return $value }
    if ($value -is [ValueType]) { return [Convert]::ToString($value,[Globalization.CultureInfo]::InvariantCulture) }
    throw "Unsupported CSV scalar type: $($value.GetType().FullName)"
}
$columns=@('scenarioId','title','trainingModule','sourceKey','route','profileId','assertionId','status','reason','durationMs','engineVersion','engineEdition','engineOS','engineBits','runId')
$flat=@(foreach ($row in $rows) {
    $projected=[ordered]@{}
    foreach ($field in $columns) {
        $value=$null
        if ($field -clike 'engine*') {
            if ($null -ne $row.engine) {
                $engineField=$field.Substring(6).ToLowerInvariant()
                $value=$row.engine.$engineField
            }
        } else { $value=$row.$field }
        $projected.Add($field,(ConvertTo-CsvScalar $value))
    }
    [pscustomobject]$projected
})
function Assert-FinalCsv($actualRows) {
    if ($actualRows.Count -ne 72) { throw 'Final CSV count mismatch' }
    for ($i=0;$i -lt 72;$i++) {
        $names=@($actualRows[$i].PSObject.Properties.Name)
        if (($names -join '|') -cne ($columns -join '|')) { throw 'Final CSV column mismatch' }
        foreach ($field in $columns) {
            $expectedValue=ConvertTo-CsvScalar $flat[$i].PSObject.Properties[$field].Value
            $actualValue=ConvertTo-CsvScalar $actualRows[$i].PSObject.Properties[$field].Value
            if ($actualValue -cne $expectedValue) {
                throw "Final CSV value mismatch: row=$($i+1), scenario=$($flat[$i].scenarioId), profile=$($flat[$i].profileId), field=$field, expected=[$expectedValue], actual=[$actualValue]"
            }
        }
    }
}
$flat | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding utf8
$lines=@('# Runtime Compatibility Report','','Scope: selected local training fixtures only.','','54 PASS, 15 BLOCKED, 3 SKIPPED across 72 scenario/profile cells.','','| Profile | Engine versions | PASS | BLOCKED | SKIPPED |','|---|---|---:|---:|---:|')
foreach ($p in $provenance) {
    $subset=@($rows | Where-Object profileId -CEQ $p.profileId)
    $lines+=("| {0} | {1} | {2} | {3} | {4} |" -f $p.profileId,($p.versions -join ', '),@($subset | Where-Object status -CEQ 'PASS').Count,@($subset | Where-Object status -CEQ 'BLOCKED').Count,@($subset | Where-Object status -CEQ 'SKIPPED').Count)
}
$lines+=@('','| Scenario | Topic | WINPS51 | PS76_WINDOWS | PS76_LINUX |','|---|---|---|---|---|')
foreach ($s in $plan.scenarios) {
    $subset=@($rows | Where-Object scenarioId -CEQ $s.id)
    $lines+=("| {0} | {1} | {2} | {3} | {4} |" -f $s.id,$s.title,$subset[0].status,$subset[1].status,$subset[2].status)
}
$lines+=@('','## Limitations','','Discovery and static hypotheses are not overwritten. PASS means one fixture assertion and cleanup on a specific profile, not universal command compatibility. Six platform-lab scenarios are deferred. Timings include process startup and are not cmdlet benchmarks. Container metadata is recorded, not independently attested. Hashes establish consistency, not authenticity. No scenarios were rerun by this acceptance gate.')
$lines | Set-Content -LiteralPath $md -Encoding utf8
$entries=@(Get-ChildItem -LiteralPath $out -File | Sort-Object Name | ForEach-Object {[ordered]@{name=$_.Name;bytes=$_.Length;sha256=(Get-FileHash -LiteralPath $_.FullName).Hash}})
$sourceEntries=@(foreach ($key in $inputs.Keys) {[ordered]@{name=$key;bytes=$inputs[$key].bytes;sha256=$inputs[$key].sha256}})
$manifest=[ordered]@{schemaVersion=1;phase='01C.4f';inputs=$sourceEntries;files=$entries}
# Validate serialized output against the in-memory projection and CSV field values.
$actual=Get-Content -LiteralPath $json -Raw | ConvertFrom-Json -DateKind String
Assert-Matrix $actual
$actualCsv=@(Import-Csv -LiteralPath $csv)
Assert-FinalCsv $actualCsv
$readManifest=$manifest | ConvertTo-Json -Depth 10 | ConvertFrom-Json -DateKind String
Assert-Manifest $out $readManifest
Write-Host '72 matrix cells, CSV projection and manifest PASS'
foreach ($case in @('changed result','missing row','changed payload hash','changed source hash','changed CSV value')) {
    $rejected=$false
    try {
        if ($case -cin @('changed result','missing row')) {
            $bad=Get-Content -LiteralPath $json -Raw | ConvertFrom-Json -DateKind String
            if ($case -ceq 'changed result') {$bad.records[0].status='FAIL'} else {$bad.records=@($bad.records | Select-Object -Skip 1)}
            Assert-Matrix $bad
        } elseif ($case -ceq 'changed CSV value') {
            $bad=@(Import-Csv -LiteralPath $csv)
            $bad[0].status='FAIL'
            Assert-FinalCsv $bad
        } else {
            $bad=$manifest | ConvertTo-Json -Depth 10 | ConvertFrom-Json -DateKind String
            if ($case -ceq 'changed payload hash') {$bad.files[0].sha256='invalid'} else {$bad.inputs[0].sha256='invalid'}
            Assert-Manifest $out $bad
        }
    } catch { if ($_.Exception.Message -cin @('Final matrix mismatch','Final payload integrity mismatch','Final input manifest mismatch') -or ($case -ceq 'changed CSV value' -and $_.Exception.Message -clike 'Final CSV value mismatch:*')) {$rejected=$true} else {throw} }
    if (-not $rejected) {throw "Invalid acceptance accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
foreach ($key in $inputs.Keys) {
    if ((Get-FileHash -LiteralPath $inputs[$key].path).Hash -cne $inputs[$key].sha256 -or (Get-Item -LiteralPath $inputs[$key].path).Length -ne $inputs[$key].bytes) { throw 'Original runtime evidence changed' }
}
Assert-Manifest $out $readManifest
Write-Host 'Original runtime evidence unchanged PASS'
# Publish the acceptance marker only after every check succeeds.
$manifest | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $manifestPath -Encoding utf8
$readManifest=Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json -DateKind String
try { Assert-Manifest $out $readManifest } catch { Remove-Item -LiteralPath $manifestPath -Force; throw }
Write-Host 'PHASE 01C.4f PASS - 72 cells, 54 PASS, 15 BLOCKED, 3 SKIPPED, 5 negative cases, 3 hashed payloads.'
Write-Host "Package: $out"
