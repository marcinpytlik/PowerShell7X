#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
function Get-Forecast($Samples,[double]$Reserve) {
    $Ordered=@($Samples | Sort-Object Time)
    if ($Ordered.Count -lt 2) { throw 'Need at least two samples' }
    $Days=($Ordered[-1].Time-$Ordered[0].Time).TotalDays
    if ($Days -le 0) { throw 'Invalid sample interval' }
    $Free=[double]$Ordered[-1].FreeGiB
    $Growth=($Ordered[0].FreeGiB-$Free)/$Days
    [pscustomobject]@{FreeGiB=$Free;GrowthGiBPerDay=$Growth;ReserveGiB=$Reserve;DaysToZero=$(if($Growth -gt 0){[math]::Max(0,$Free/$Growth)});DaysToReserve=$(if($Free -le $Reserve){0}elseif($Growth -gt 0){($Free-$Reserve)/$Growth});Source='SIMULATED'}
}
$Start=[datetime]'2026-01-01'
$Samples=@(0..4 | ForEach-Object { [pscustomobject]@{Time=$Start.AddDays($_);FreeGiB=550-25*$_} })
$Result=Get-Forecast $Samples 100
$Flat=Get-Forecast @([pscustomobject]@{Time=$Start;FreeGiB=450},[pscustomobject]@{Time=$Start.AddDays(1);FreeGiB=450}) 100
if ($Result.DaysToZero -ne 18 -or $Result.DaysToReserve -ne 14 -or $null -ne $Flat.DaysToZero) { throw 'Forecast assertion failed' }
Write-Host '=== Capacity history ==='
$Samples | Format-Table -AutoSize | Out-Host
Write-Host '=== Forecast ==='
$Result | Format-List | Out-Host
Write-Host 'DEMO 034: PASS'
