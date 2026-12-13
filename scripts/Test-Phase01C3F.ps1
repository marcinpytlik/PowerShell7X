#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][string]$PackagePath,[Parameter(Mandatory)][string]$WinPS51PackagePath)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
Import-Module (Join-Path $PSScriptRoot 'Private/ProbeEvidence.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/CommandResolution.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/EvidencePackage.psm1') -Force
$null=Assert-ProfilePackage $PackagePath 'PS76_WINDOWS'
$null=Assert-WinPS51Package $WinPS51PackagePath
Write-Host 'Both Windows package contracts PASS'
$a=Read-EvidenceJson (Join-Path $PackagePath 'evidence-manifest.json')
$b=Read-EvidenceJson (Join-Path $WinPS51PackagePath 'evidence-manifest.json')
if ($a.matrixSha256 -cne $b.matrixSha256 -or $a.upstreamCommit -cne $b.upstreamCommit) { throw 'Cross-profile baseline mismatch' }
Write-Host 'Cross-profile baseline PASS'
$rejected=$false
try { $null=Assert-ProfilePackage $PackagePath 'WINPS51' } catch { if ($_.Exception.Message -ceq 'Invalid package manifest') {$rejected=$true} else {throw} }
if (-not $rejected) { throw 'Wrong profile accepted' }
Write-Host 'Wrong profile rejection PASS'
$temp=Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-'+[guid]::NewGuid())
try {
    Copy-Item -LiteralPath $PackagePath -Destination $temp -Recurse
    [IO.File]::AppendAllText((Join-Path $temp 'resolution-summary.csv'),'tampered')
    $rejected=$false
    try { $null=Assert-ProfilePackage $temp 'PS76_WINDOWS' } catch { if ($_.Exception.Message -ceq 'Package hash mismatch: resolution-summary.csv') {$rejected=$true} else {throw} }
    if (-not $rejected) { throw 'Tampered package accepted' }
    Write-Host 'Tampered package rejection PASS'
} finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force } }
Write-Host 'PHASE 01C.3f PASS - both Windows profiles, shared baseline, wrong profile and tamper rejection; execution NOT_TESTED.'
