#Requires -Version 5.1
# RT02: Time intervals | M03
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
$interval=New-TimeSpan -Minutes 1 -Seconds 30
$interval.TotalSeconds -eq 90
