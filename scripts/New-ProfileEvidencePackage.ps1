#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][ValidateSet('WINPS51','PS76_WINDOWS')][string]$ProfileId,[string]$MatrixPath,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$true
if (-not $IsWindows -or -not [Environment]::Is64BitProcess) { throw 'Run in 64-bit PowerShell 7.6 on Windows' }
$root=Split-Path -Parent $PSScriptRoot
if ($PSVersionTable.PSVersion.Major -ne 7 -or $PSVersionTable.PSVersion.Minor -ne 6) { throw 'Orchestrator must be PowerShell 7.6' }
$exe=if ($ProfileId -eq 'WINPS51') { Join-Path $env:SystemRoot 'System32/WindowsPowerShell/v1.0/powershell.exe' } else { Join-Path $PSHOME 'pwsh.exe' }
$phase=if ($ProfileId -eq 'WINPS51') {'01C.3e'} else {'01C.3f'}
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Profile executable not found' }
if (-not $MatrixPath) { $MatrixPath=Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
if (-not $OutputRoot) { $OutputRoot=Join-Path $root ('artifacts/phase-'+$phase.ToLowerInvariant().Replace('.','')+'/'+$ProfileId) }
$MatrixPath=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($MatrixPath)
$OutputRoot=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputRoot)
$commit=git -C $root rev-parse HEAD
if (@(git -C $root status --porcelain --untracked-files=all).Count -ne 0) { throw 'Repository must be clean' }
Import-Module (Join-Path $PSScriptRoot 'Private/ProbeEvidence.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/CommandResolution.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/EvidencePackage.psm1') -Force
$hash=(Get-FileHash -LiteralPath $MatrixPath).Hash
$dir=Join-Path $OutputRoot ([guid]::NewGuid().ToString())
$null=New-Item -ItemType Directory -Path $dir
try {
    Copy-Item -LiteralPath $MatrixPath -Destination (Join-Path $dir 'matrix.json')
    Copy-Item -LiteralPath (Join-Path $root 'docs/compatibility/probe-evidence-schema.json') -Destination (Join-Path $dir 'contract.json')
    foreach ($name in @('evidence.json','repeat-evidence.json')) {
        & $exe -NoProfile -NonInteractive -File (Join-Path $PSScriptRoot 'Invoke-CompatibilityProbe.ps1') -MatrixPath (Join-Path $dir 'matrix.json') -OutputPath (Join-Path $dir $name) -IncludeModuleMetadata -IncludeResolution
    }
    $matrix=Read-EvidenceJson (Join-Path $dir 'matrix.json')
    $contract=Read-EvidenceJson (Join-Path $dir 'contract.json')
    $first=Read-EvidenceJson (Join-Path $dir 'evidence.json')
    $second=Read-EvidenceJson (Join-Path $dir 'repeat-evidence.json')
    $null=Assert-ProfileReport $first $matrix $hash $contract $ProfileId
    $null=Assert-ProfileReport $second $matrix $hash $contract $ProfileId
    Write-EvidenceJson (Join-Path $dir 'host-summary.json') $first.host
    $first.records | Select-Object key,effectiveName,discovery,execution | Export-Csv -LiteralPath (Join-Path $dir 'discovery-summary.csv') -NoTypeInformation -Encoding utf8
    $first.moduleInventory | Select-Object name,version,loaded,exportMetadataStatus,@{n='exportCount';e={$_.exports.Count}} | Export-Csv -LiteralPath (Join-Path $dir 'module-summary.csv') -NoTypeInformation -Encoding utf8
    $first.resolution | Select-Object key,originalName,collision,aliasComparison,precedence,execution | Export-Csv -LiteralPath (Join-Path $dir 'resolution-summary.csv') -NoTypeInformation -Encoding utf8
    $index=@{}; foreach ($row in $first.records) { $index.Add($row.key,$row.discovery) }
    $changes=@($second.records | Where-Object { $_.discovery -cne $index[$_.key] }).Count
    $index=@{}; foreach ($row in $first.resolution) { $index.Add($row.key,($row.collision+'|'+$row.alias.state+'|'+$row.aliasComparison)) }
    $resolutionChanges=@($second.resolution | Where-Object { ($_.collision+'|'+$_.alias.state+'|'+$_.aliasComparison) -cne $index[$_.key] }).Count
    if ($changes -ne 0 -or $resolutionChanges -ne 0) { throw "Repeat drift: discovery=$changes resolution=$resolutionChanges" }
    if ((Get-FileHash -LiteralPath $MatrixPath).Hash -cne $hash -or (git -C $root rev-parse HEAD) -cne $commit -or @(git -C $root status --porcelain --untracked-files=all).Count -ne 0) { throw 'Input or collector changed during collection' }
    Write-EvidenceJson (Join-Path $dir 'validation.json') ([ordered]@{status='PASS';discoveryChanges=$changes;resolutionChanges=$resolutionChanges;records=$first.records.Count;execution='NOT_TESTED'})
    $entries=@(Get-ChildItem -LiteralPath $dir -File | Sort-Object Name | ForEach-Object { [ordered]@{name=$_.Name;bytes=$_.Length;sha256=(Get-FileHash -LiteralPath $_.FullName).Hash} })
    Write-EvidenceJson (Join-Path $dir 'evidence-manifest.json') ([ordered]@{schemaVersion=1;profileId=$ProfileId;collectorCommit=$commit;upstreamCommit=$first.upstreamCommit;matrixSha256=$hash;runId=$first.runId;repeatRunId=$second.runId;files=$entries})
    $null=Assert-ProfilePackage $dir $ProfileId
    Write-Host "PHASE $phase COLLECTION PASS - $ProfileId, 188 records, repeat stable, 9 hashed files; execution NOT_TESTED."
    Write-Host "Package: $dir"
} catch {
    Write-Warning "Collection failed; incomplete package retained for diagnosis: $dir"
    throw
}
