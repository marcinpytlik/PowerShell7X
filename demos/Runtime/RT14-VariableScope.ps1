#Requires -Version 5.1
# RT14: Variables and scope | M06
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
$TrainingValue=42
(Get-Variable -Name TrainingValue -Scope Local -ValueOnly) -eq 42
