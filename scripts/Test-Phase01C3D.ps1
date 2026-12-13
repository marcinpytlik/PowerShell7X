#Requires -Version 5.1
[CmdletBinding()]
param([string]$MatrixPath)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
if (-not $MatrixPath) { $MatrixPath=Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
Import-Module (Join-Path $PSScriptRoot 'Private/CommandResolution.psm1') -Force
$hash=(Get-FileHash -LiteralPath $MatrixPath).Hash
$commands=@{'Get-Thing'=$true}
$cases=@(
    @{name='chain';aliases=@{a='b';b='Get-Thing'};expected='TARGET_IN_SESSION'}
    @{name='cycle';aliases=@{a='b';b='a'};expected='CYCLE'}
    @{name='missing';aliases=@{a='Get-Missing'};expected='TARGET_NOT_IN_SESSION'}
    @{name='complex';aliases=@{a='Module\Get-Thing'};expected='COMPLEX_TARGET_DEFERRED'}
    @{name='not alias';aliases=@{};expected='NOT_ALIAS'}
)
foreach ($case in $cases) {
    $outcome=Resolve-ProbeAlias -Name a -Aliases $case.aliases -Commands $commands
    if ($outcome.state -cne $case.expected) { throw "Alias fixture failed: $($case.name)" }
    Write-Host "Alias $($case.name) PASS"
}
$depth=@{}; for ($i=0;$i -lt 33;$i++) { $depth['a'+$i]='a'+($i+1) }
if ((Resolve-ProbeAlias -Name a0 -Aliases $depth -Commands $commands).state -cne 'DEPTH_LIMIT') { throw 'Depth guard failed' }
Write-Host 'Alias depth guard PASS'
$temp=Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-'+[guid]::NewGuid())
try {
    $path=Join-Path $temp 'report.json'
    & (Join-Path $PSScriptRoot 'Invoke-CompatibilityProbe.ps1') -MatrixPath $MatrixPath -OutputPath $path -IncludeModuleMetadata -IncludeResolution
    $json=[IO.File]::ReadAllText($path)
    $report=if ($PSVersionTable.PSVersion -ge [version]'7.5') { $json | ConvertFrom-Json -DateKind String } else { $json | ConvertFrom-Json }
    if ($report.resolution.Count -ne 188 -or -not (Assert-ProbeResolution -Report $report)) { throw 'Resolution contract failed' }
    foreach ($key in @('cd','iex','irm')) {
        $row=@($report.resolution | Where-Object key -EQ $key)
        if ($row.Count -ne 1 -or $row[0].aliasComparison -cne 'EXPECTED_TARGET_MATCH') { throw "Expected alias mismatch: $key" }
    }
    Write-Host 'Original alias targets PASS'
    $report.resolution[1].key=$report.resolution[0].key
    $rejected=$false
    try { $null=Assert-ProbeResolution -Report $report } catch { if ($_.Exception.Message -ceq 'Invalid resolution record') {$rejected=$true} else {throw} }
    if (-not $rejected) { throw 'Duplicate resolution key accepted' }
    if ((Get-FileHash -LiteralPath $MatrixPath).Hash -cne $hash) { throw 'Matrix modified' }
    Write-Host 'Duplicate resolution rejection PASS'
    Write-Host "PHASE 01C.3d PASS - $($report.profileId), 188 resolution records, alias fixtures, depth guard, contract and integrity; execution NOT_TESTED."
} finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force } }
