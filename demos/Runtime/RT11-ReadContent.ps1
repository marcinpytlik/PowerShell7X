#Requires -Version 5.1
# RT11: Read fixture content | M04
# Run only through the controlled worker; output is one Boolean assertion.
param([Parameter(Mandatory)][string]$FixtureRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not (Test-Path -LiteralPath $FixtureRoot -PathType Container)) { throw 'Missing fixture root' }
$path=Join-Path $FixtureRoot 'lines.txt'
[IO.File]::WriteAllLines($path,[string[]]@('alpha','beta'),[Text.UTF8Encoding]::new($false))
$lines=@(Get-Content -LiteralPath $path -Encoding UTF8)
($lines -join ',') -ceq 'alpha,beta'
