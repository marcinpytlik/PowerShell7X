#Requires -Version 5.1
# RT03: Random numbers | M03
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
# Maximum is exclusive.
$value=Get-Random -Minimum 1 -Maximum 10
$value -is [int] -and $value -ge 1 -and $value -le 9
