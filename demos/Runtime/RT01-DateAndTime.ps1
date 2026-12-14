#Requires -Version 5.1
# RT01: Date and time | M02
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
$date=Get-Date -Year 2024 -Month 2 -Day 29 -Hour 12 -Minute 0 -Second 0
$date.Year -eq 2024 -and $date.Month -eq 2 -and $date.Day -eq 29
