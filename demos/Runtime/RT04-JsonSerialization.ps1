#Requires -Version 5.1
# RT04: JSON serialization | M03
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
$fixture=[pscustomobject]@{Name='Lab';Count=2}
$json=$fixture | ConvertTo-Json -Compress
$roundtrip=$json | ConvertFrom-Json
$roundtrip.Name -ceq 'Lab' -and $roundtrip.Count -eq 2
