#Requires -Version 5.1
# RT10: Rename test file | M04
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
$old=Join-Path $FixtureRoot 'old.txt'
$new=Join-Path $FixtureRoot 'new.txt'
[IO.File]::WriteAllText($old,'Lab')
Rename-Item -LiteralPath $old -NewName 'new.txt'
(-not (Test-Path -LiteralPath $old)) -and [IO.File]::ReadAllText($new) -ceq 'Lab'
