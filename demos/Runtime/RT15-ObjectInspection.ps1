#Requires -Version 5.1
# RT15: Object inspection | M03
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
$fixture=[pscustomobject]@{Name='Lab'}
$members=@($fixture | Get-Member -Name Name -MemberType NoteProperty)
$members.Count -eq 1 -and $members[0].Name -ceq 'Name'
