#Requires -Version 7.4
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not $IsWindows -or $PSVersionTable.PSEdition -ne 'Core') { throw 'WU-04B requires PowerShell Core on Windows.' }
# Windows PowerShell Desktop is used only as a syntax parser on fixed repository source files.
$desktop = Join-Path $env:SystemRoot 'System32/WindowsPowerShell/v1.0/powershell.exe'
if (-not (Test-Path -LiteralPath $desktop -PathType Leaf)) { throw 'Windows PowerShell 5.1 executable not found.' }
& $desktop -NoLogo -NoProfile -NonInteractive -File (Join-Path $PSScriptRoot 'Test-WU04BWorkerSyntax.ps1')
if ($LASTEXITCODE -ne 0) { throw "Desktop syntax gate failed: $LASTEXITCODE" }
# Same gate used by operator and hosted runner. Dependency provisioning is outside this script.
& (Join-Path $PSScriptRoot 'Test-WU04A.ps1')
Write-Output 'WU-04B: PASS (Desktop worker syntax and offline quality; live integration NOT RUN)'
