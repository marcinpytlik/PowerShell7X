#Requires -Version 5.1
[CmdletBinding()]
param([string]$MatrixPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/ProbeEvidence.psm1') -Force -ErrorAction Stop
if (-not $MatrixPath) { $MatrixPath = Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
$m = Get-Content -LiteralPath $MatrixPath -Raw | ConvertFrom-Json
$hash = (Get-FileHash -LiteralPath $MatrixPath -Algorithm SHA256).Hash
$p = Get-Content -LiteralPath (Join-Path $root 'docs/compatibility/probe-evidence-schema.json') -Raw | ConvertFrom-Json
function New-Fixture {
    param($Profile)
    $records = @(foreach ($row in $m.matrix | Where-Object platform -CEQ $Profile.id) {
        [pscustomobject]@{key=$row.key;effectiveName=$row.effectiveName;discovery='SKIPPED';execution='NOT_TESTED';matches=@();reason='Synthetic contract fixture'}
    })
    [pscustomobject]@{schemaVersion=1;mode='DISCOVERY_ONLY';evidenceKind='SYNTHETIC';runId=[guid]::NewGuid().ToString();capturedUtc='2026-12-13T00:00:00Z';upstreamCommit=$m.upstreamCommit;matrixSha256=$hash;profileId=$Profile.id;host=[pscustomobject]@{psVersion=($Profile.versionPrefix+'.0');psEdition=$Profile.edition;os=$Profile.os;osVersion='synthetic';architecture='synthetic';moduleAutoLoading='None';scope='LOCAL_DISCOVERY_ONLY'};records=$records}
}
foreach ($profile in $p.profiles) {
    $fixture = New-Fixture $profile
    if ($fixture.records.Count -ne 188 -or -not (Assert-ProbeEvidence -Report $fixture -Matrix $m -MatrixSha256 $hash -Contract $p -AllowSynthetic)) { throw 'Positive fixture failed' }
    Write-Host "$($profile.id) synthetic contract PASS"
}
$profile = $p.profiles[0]
$cases = @(
    @{name='Synthetic default rejection';mutate={param($f)};allow=$false;error='Synthetic evidence is not runtime evidence'}
    @{name='Wrong hash';mutate={param($f) $f.matrixSha256='bad'};allow=$true;error='Matrix identity mismatch'}
    @{name='Wrong platform';mutate={param($f) $f.host.os='Linux'};allow=$true;error='Host/profile mismatch'}
    @{name='Autoload enabled';mutate={param($f) $f.host.moduleAutoLoading='All'};allow=$true;error='Unsafe discovery scope'}
    @{name='Missing row';mutate={param($f) $f.records=@($f.records | Select-Object -Skip 1)};allow=$true;error='Evidence coverage mismatch'}
    @{name='Duplicate key';mutate={param($f) $f.records[1]=$f.records[0]};allow=$true;error='Evidence key mismatch'}
    @{name='Execution fabricated';mutate={param($f) $f.records[0].execution='PASS'};allow=$true;error='Invalid evidence state'}
    @{name='Found without match';mutate={param($f) $f.records[0].discovery='FOUND_LOADED'};allow=$true;error='Found state requires one match'}
    @{name='Wrong target';mutate={param($f) $f.records[0].effectiveName='unrelated'};allow=$true;error='Evidence key mismatch'}
)
foreach ($case in $cases) {
    $f = New-Fixture $profile
    & $case.mutate $f
    $rejected = $false
    try { $null = Assert-ProbeEvidence -Report $f -Matrix $m -MatrixSha256 $hash -Contract $p -AllowSynthetic:$case.allow }
    catch { if ($_.Exception.Message -ceq $case.error) { $rejected=$true } else { throw } }
    if (-not $rejected) { throw "Negative fixture accepted: $($case.name)" }
    Write-Host "$($case.name) rejection PASS"
}
$f = New-Fixture $profile
$f.records[0].discovery='FOUND_AVAILABLE_METADATA'
$f.records[0].matches=@([pscustomobject]@{name=$f.records[0].effectiveName;commandType='Cmdlet';moduleName='Synthetic.Module';moduleVersion='1.0';moduleLoaded=$false;resolvedName=$null;source='MODULE_EXPORT_METADATA'})
if (-not (Assert-ProbeEvidence -Report $f -Matrix $m -MatrixSha256 $hash -Contract $p -AllowSynthetic)) { throw 'Metadata fixture failed' }
Write-Host 'Available metadata fixture PASS'
Write-Host 'PHASE 01C.3a PASS - 3 synthetic profiles, 9 negative cases, metadata fixture; runtime NOT_TESTED.'
