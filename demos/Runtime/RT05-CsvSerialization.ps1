#Requires -Version 5.1
# RT05: CSV serialization | M03
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
$fixture=@([pscustomobject]@{Name='Alpha';Count=1},[pscustomobject]@{Name='Beta';Count=2})
$csv=$fixture | ConvertTo-Csv -NoTypeInformation
$rows=@($csv | ConvertFrom-Csv)
$rows.Count -eq 2 -and $rows[0].Name -ceq 'Alpha' -and $rows[1].Count -ceq '2'
