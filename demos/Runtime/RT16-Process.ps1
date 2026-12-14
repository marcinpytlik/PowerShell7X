#Requires -Version 5.1
# RT16: Processes | M02
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
# Read only our own process.
$process=Get-Process -Id $PID
$process.Id -eq $PID
