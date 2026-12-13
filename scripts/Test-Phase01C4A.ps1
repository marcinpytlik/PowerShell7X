#Requires -Version 5.1
[CmdletBinding()]
param([string]$MatrixPath,[Parameter(Mandatory)][string]$AcceptancePath)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/RuntimeEvidence.psm1') -Force
if (-not $MatrixPath) { $MatrixPath=Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
function Read-Json([string]$Path) {
    Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
}
$matrix=Read-Json $MatrixPath
$mh=(Get-FileHash -LiteralPath $MatrixPath).Hash
$manifestPath=Join-Path $AcceptancePath 'acceptance-manifest.json'
$ah=(Get-FileHash -LiteralPath $manifestPath).Hash
$manifest=Read-Json $manifestPath
$expected=@('acceptance-report.json','compatibility-audit.md','reconciled-matrix.csv','reconciled-matrix.json','reconciliation-summary.csv')
$seen=@{}
if ($manifest.schemaVersion -ne 1 -or $manifest.phase -cne '01C.3i' -or $manifest.files.Count -ne 5) { throw 'Invalid discovery acceptance manifest' }
foreach ($entry in $manifest.files) {
    if ($entry.name -cnotin $expected -or $seen.ContainsKey($entry.name)) { throw 'Invalid discovery acceptance filename' }
    $seen.Add($entry.name,$true)
    $path=Join-Path $AcceptancePath $entry.name
    if ((Get-FileHash -LiteralPath $path).Hash -cne $entry.sha256 -or (Get-Item -LiteralPath $path).Length -ne $entry.bytes) { throw 'Discovery acceptance integrity mismatch' }
}
$a=Read-Json (Join-Path $AcceptancePath 'acceptance-report.json')
if ($a.status -cne 'PASS' -or $a.scope -cne 'DISCOVERY_ONLY' -or $a.execution -cne 'NOT_TESTED' -or $a.matrixSha256 -cne $mh -or $a.upstreamCommit -cne $matrix.upstreamCommit -or $a.statistics.cells -ne 564 -or $a.negativeTests.Count -ne 13) { throw 'Discovery acceptance baseline mismatch' }
Write-Host 'Accepted discovery baseline PASS'
$contract=Read-Json (Join-Path $root 'docs/compatibility/runtime-evidence-schema.json')
# Synthetic fixtures are data only. No command or module from the matrix is invoked.
$registry=[pscustomobject]@{schemaVersion=1;mode='SYNTHETIC_ONLY';scenarios=@(
    foreach ($profile in $contract.profiles) {
        $row=@($matrix.matrix | Where-Object platform -CEQ $profile | Select-Object -First 1)[0]
        foreach ($stage in $contract.stages) { [pscustomobject]@{id=($profile+'-'+$stage);profileId=$profile;key=$row.key;stage=$stage;approval='SYNTHETIC_ONLY'} }
    }
)}
$registryText=ConvertTo-Json -InputObject $registry -Depth 10 -Compress
$sha=[Security.Cryptography.SHA256]::Create()
try { $rh=[BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($registryText))).Replace('-','') } finally { $sha.Dispose() }
function New-Fixture([string]$Profile) {
    [pscustomobject]@{schemaVersion=1;mode=$contract.mode;evidenceKind='SYNTHETIC';runId=[guid]::NewGuid().ToString();profileId=$Profile;upstreamCommit=$matrix.upstreamCommit;matrixSha256=$mh;acceptanceManifestSha256=$ah;scenarioRegistrySha256=$rh;records=@(
        foreach ($scenario in @($registry.scenarios | Where-Object profileId -CEQ $Profile)) {
            [pscustomobject]@{scenarioId=$scenario.id;key=$scenario.key;stage=$scenario.stage;status='NOT_TESTED';reason='Synthetic fixture';durationMs=0;assertions=@()}
        }
    )}
}
$argsMap=@{Contract=$contract;Matrix=$matrix;MatrixSha256=$mh;AcceptanceManifestSha256=$ah;ScenarioRegistrySha256=$rh;ScenarioRegistry=$registry}
foreach ($profile in $contract.profiles) {
    $fixture=New-Fixture $profile
    $null=Assert-RuntimeEvidence -Report $fixture @argsMap -AllowSynthetic
    $fixture.records[0].status='PASS'; $fixture.records[0].durationMs=1; $fixture.records[0].assertions=@([pscustomobject]@{id='synthetic';status='PASS'})
    $null=Assert-RuntimeEvidence -Report $fixture @argsMap -AllowSynthetic
    Write-Host "$profile synthetic runtime contract PASS"
}
$cases=[ordered]@{
    'observed disabled'={param($j) $j.evidenceKind='OBSERVED'}
    'wrong matrix hash'={param($j) $j.matrixSha256='WRONG'}
    'wrong acceptance hash'={param($j) $j.acceptanceManifestSha256='WRONG'}
    'wrong registry hash'={param($j) $j.scenarioRegistrySha256='WRONG'}
    'wrong profile'={param($j) $j.profileId='OTHER'}
    'missing scenario'={param($j) $j.records=@($j.records | Select-Object -Skip 1)}
    'duplicate scenario'={param($j) $j.records[1]=$j.records[0]}
    'unknown scenario'={param($j) $j.records[0].scenarioId='UNKNOWN'}
    'wrong stage'={param($j) $j.records[0].stage='SEMANTICS'}
    'pass without assertion'={param($j) $j.records[0].status='PASS'}
    'fail without assertion'={param($j) $j.records[0].status='FAIL'}
    'negative duration'={param($j) $j.records[0].durationMs=-1}
    'skipped with execution data'={param($j) $j.records[0].status='SKIPPED';$j.records[0].durationMs=1}
}
foreach ($label in $cases.Keys) {
    $fixture=New-Fixture 'WINPS51'
    & $cases[$label] $fixture
    $rejected=$false
    try { $null=Assert-RuntimeEvidence -Report $fixture @argsMap -AllowSynthetic } catch { $rejected=$true }
    if (-not $rejected) { throw "Runtime negative case accepted: $label" }
    Write-Host "Rejected: $label PASS"
}
$rejected=$false
try { $null=Assert-RuntimeEvidence -Report (New-Fixture 'WINPS51') @argsMap } catch { if ($_.Exception.Message -ceq 'Synthetic runtime evidence rejected') {$rejected=$true} else {throw} }
if (-not $rejected) { throw 'Synthetic default rejection failed' }
Write-Host 'Synthetic default rejection PASS'
if ((Get-FileHash -LiteralPath $MatrixPath).Hash -cne $mh -or (Get-FileHash -LiteralPath $manifestPath).Hash -cne $ah) { throw 'Runtime baseline changed' }
Write-Host 'PHASE 01C.4a PASS - 3 synthetic profiles, 14 negative cases, discovery baseline preserved; observed runtime disabled.'
