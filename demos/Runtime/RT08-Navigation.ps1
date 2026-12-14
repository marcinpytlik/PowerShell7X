#Requires -Version 5.1
# RT08: Filesystem navigation | M04
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
$original=(Get-Location).Path
$visited=$false
try {
    Set-Location -LiteralPath $FixtureRoot
    $visited=(Get-Location).Path -ceq $FixtureRoot
} finally { Set-Location -LiteralPath $original }
$visited -and (Get-Location).Path -ceq $original
