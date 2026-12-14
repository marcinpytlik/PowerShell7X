#Requires -Version 5.1
# RT09: Create test directory | M04
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
$path=Join-Path $FixtureRoot 'child'
$null=New-Item -ItemType Directory -Path $path
Test-Path -LiteralPath $path -PathType Container
