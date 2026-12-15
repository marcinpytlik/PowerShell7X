#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Before=@{Logs=20;Temp=10;Data=200}
$After=@{Logs=90;Temp=15;Data=200}
$Rows=@(foreach($k in $Before.Keys){[pscustomobject]@{Folder=$k;BeforeGiB=$Before[$k];AfterGiB=$After[$k];GrowthGiB=$After[$k]-$Before[$k]}})
$Rows=@($Rows | Sort-Object GrowthGiB -Descending)
$FreeDrop=80;$Explained=($Rows|Measure-Object GrowthGiB -Sum).Sum
if ($Rows[0].Folder -ne 'Logs' -or $FreeDrop-$Explained -ne 5) { throw 'Disk incident assertion failed' }
Write-Host '=== Folder growth ==='
$Rows | Format-Table -AutoSize | Out-Host
Write-Host '=== Capacity reconciliation ==='
[pscustomobject]@{FreeDropGiB=$FreeDrop;AccountedGiB=$Explained;UnexplainedGiB=$FreeDrop-$Explained;Action='Investigate writer and retention; no deletion';Source='SIMULATED'} | Format-List | Out-Host
Write-Host 'DEMO 049: PASS'
