#Requires -Version 5.1
# RT07: CSV round trip | M03
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
$path=Join-Path $FixtureRoot 'sample.csv'
@([pscustomobject]@{Name='Alpha';Count=1},[pscustomobject]@{Name='Beta';Count=2}) | Export-Csv -LiteralPath $path -Encoding UTF8 -NoTypeInformation
$rows=@(Import-Csv -LiteralPath $path -Encoding UTF8)
$rows.Count -eq 2 -and $rows[0].Name -ceq 'Alpha' -and $rows[1].Count -ceq '2'
