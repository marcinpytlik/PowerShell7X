#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][string]$PackagePath)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
Import-Module (Join-Path $PSScriptRoot 'Private/ProbeEvidence.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/CommandResolution.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/EvidencePackage.psm1') -Force
$null=Assert-WinPS51Package $PackagePath
Write-Host 'Package contract and integrity PASS'
$temp=Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-'+[guid]::NewGuid())
try {
    Copy-Item -LiteralPath $PackagePath -Destination $temp -Recurse
    [IO.File]::AppendAllText((Join-Path $temp 'discovery-summary.csv'),'tampered')
    $rejected=$false
    try { $null=Assert-WinPS51Package $temp } catch { if ($_.Exception.Message -ceq 'Package hash mismatch: discovery-summary.csv') {$rejected=$true} else {throw} }
    if (-not $rejected) { throw 'Tampered package accepted' }
    Write-Host 'Tampered package rejection PASS'
} finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force } }
Write-Host 'PHASE 01C.3e PASS - independent package validation and tamper rejection; execution NOT_TESTED.'
