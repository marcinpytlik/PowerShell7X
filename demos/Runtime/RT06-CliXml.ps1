#Requires -Version 5.1
# RT06: CliXML export | M06
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
# Only primitive, non-secret data.
$path=Join-Path $FixtureRoot 'sample.xml'
[pscustomobject]@{Name='Lab'} | Export-Clixml -LiteralPath $path
$roundtrip=Import-Clixml -LiteralPath $path
(Test-Path -LiteralPath $path -PathType Leaf) -and $roundtrip.Name -ceq 'Lab'
