#Requires -Version 5.1
# RT12: Write fixture output | M04
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
$path=Join-Path $FixtureRoot 'output.txt'
'Lab' | Out-File -LiteralPath $path -Encoding UTF8
[IO.File]::ReadAllText($path).TrimEnd([char[]]@([char]13,[char]10)) -ceq 'Lab'
