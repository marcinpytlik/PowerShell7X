#Requires -Version 7.6
[CmdletBinding()]
param([switch]$PassThru)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not (Get-Module -ListAvailable Pester | Where-Object Version -ge ([version]'5.0'))) { throw 'Pester 5 required' }
Import-Module Pester -MinimumVersion 5.0
$Lab = Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-' + [guid]::NewGuid())
[void](New-Item -ItemType Directory -Path $Lab)
try {
    $FunctionFile = Join-Path $Lab 'Storage.ps1'
    @'
function Get-StorageEstimate {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidateRange(0,1000000)][decimal]$DailyGiB,
        [Parameter(Mandatory)][ValidateRange(1,365)][int]$Days
    )
    return ($DailyGiB * $Days)
}
'@ | Set-Content -LiteralPath $FunctionFile
    $Test = Join-Path $Lab 'Storage.Tests.ps1'
    @'
BeforeAll { . (Join-Path $PSScriptRoot 'Storage.ps1') }
Describe 'Get-StorageEstimate' {
    It 'calculates monthly storage' { Get-StorageEstimate -DailyGiB 25 -Days 30 | Should -Be 750 }
    It 'supports fractional usage' { Get-StorageEstimate -DailyGiB 1.5 -Days 2 | Should -Be 3 }
    It 'accepts zero usage' { Get-StorageEstimate -DailyGiB 0 -Days 1 | Should -Be 0 }
    It 'accepts upper day boundary' { Get-StorageEstimate -DailyGiB 1 -Days 365 | Should -Be 365 }
    It 'rejects negative usage' { { Get-StorageEstimate -DailyGiB -1 -Days 1 } | Should -Throw }
    It 'rejects zero days' { { Get-StorageEstimate -DailyGiB 1 -Days 0 } | Should -Throw }
    It 'rejects days above limit' { { Get-StorageEstimate -DailyGiB 1 -Days 366 } | Should -Throw }
}
'@ | Set-Content -LiteralPath $Test
    $Result = Invoke-Pester -Path $Test -PassThru -Output $(if ($PassThru) {'None'} else {'Detailed'})
    if ($Result.Result -ne 'Passed' -or $Result.TotalCount -ne 7 -or $Result.PassedCount -ne 7 -or $Result.FailedCount -ne 0) { throw 'Pester acceptance failed' }
    $Report = [pscustomobject]@{ Total = $Result.TotalCount; Passed = $Result.PassedCount; Failed = $Result.FailedCount; Result = [string]$Result.Result }
}
finally { Remove-Item -LiteralPath $Lab -Recurse -Force }
$Report | Add-Member -NotePropertyName CleanedUp -NotePropertyValue (-not (Test-Path -LiteralPath $Lab))
if ($PassThru) { return $Report }
$Report | Format-List | Out-Host
