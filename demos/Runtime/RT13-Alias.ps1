#Requires -Version 5.1
# RT13: Aliases | M01
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
$alias=Get-Alias -Name cd
$alias.Definition -ieq 'Set-Location'
