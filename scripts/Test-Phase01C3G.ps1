#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][string]$PackagePath,[Parameter(Mandatory)][string]$WinPS51PackagePath,[Parameter(Mandatory)][string]$PS76WindowsPackagePath)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
Import-Module (Join-Path $PSScriptRoot 'Private/ProbeEvidence.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/CommandResolution.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/EvidencePackage.psm1') -Force
$null=Assert-ProfilePackage $PackagePath 'PS76_LINUX'
$null=Assert-ProfilePackage $WinPS51PackagePath 'WINPS51'
$null=Assert-ProfilePackage $PS76WindowsPackagePath 'PS76_WINDOWS'
Write-Host 'Three profile package contracts PASS'
$manifests=@(foreach ($path in @($PackagePath,$WinPS51PackagePath,$PS76WindowsPackagePath)) { Read-EvidenceJson (Join-Path $path 'evidence-manifest.json') })
if (@($manifests.matrixSha256 | Sort-Object -Unique).Count -ne 1 -or @($manifests.upstreamCommit | Sort-Object -Unique).Count -ne 1) { throw 'Cross-profile baseline mismatch' }
Write-Host 'Three profile baseline PASS'
$rejected=$false
try { $null=Assert-ProfilePackage $PackagePath 'PS76_WINDOWS' } catch { if ($_.Exception.Message -ceq 'Invalid package manifest') {$rejected=$true} else {throw} }
if (-not $rejected) { throw 'Wrong profile accepted' }
Write-Host 'Wrong profile rejection PASS'
$temp=Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-'+[guid]::NewGuid())
try {
    Copy-Item -LiteralPath $PackagePath -Destination $temp -Recurse
    [IO.File]::AppendAllText((Join-Path $temp 'container-summary.json'),'tampered')
    $rejected=$false
    try { $null=Assert-ProfilePackage $temp 'PS76_LINUX' } catch { if ($_.Exception.Message -ceq 'Package hash mismatch: container-summary.json') {$rejected=$true} else {throw} }
    if (-not $rejected) { throw 'Tampered container evidence accepted' }
    Write-Host 'Tampered container evidence rejection PASS'
} finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force } }
Write-Host 'PHASE 01C.3g PASS - three profiles, shared baseline, container evidence and tamper rejection; execution NOT_TESTED.'
