#Requires -Version 5.1
# RT18: Pipeline | M03
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
# Fixed predicate, not a user-provided scriptblock.
$result=@(1,2,3,4 | Where-Object { $_ % 2 -eq 0 })
($result -join ',') -ceq '2,4'
