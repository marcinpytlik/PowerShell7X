#Requires -Version 5.1
# RT24: Error handling | M07
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
$caught=$false
try { throw 'Training fixture exception' }
catch { $caught=$_.Exception.Message -ceq 'Training fixture exception' }
$caught
