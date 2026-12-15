#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Start=[datetime]'2026-01-01T04:00:00'
$Events=@(
    [pscustomobject]@{Time=$Start;Provider='Microsoft-Windows-Kernel-Power';Id=41}
    [pscustomobject]@{Time=$Start.AddSeconds(5);Provider='EventLog';Id=6008}
    [pscustomobject]@{Time=$Start.AddSeconds(6);Provider='EventLog';Id=6005}
)
$Unexpected=@($Events|Where-Object {($_.Provider -eq 'Microsoft-Windows-Kernel-Power' -and $_.Id -eq 41) -or ($_.Provider -eq 'EventLog' -and $_.Id -eq 6008)}).Count -gt 0
if (-not $Unexpected) { throw 'Restart incident assertion failed' }
Write-Host '=== Event timeline ==='
$Events | Sort-Object Time | Format-Table -AutoSize | Out-Host
Write-Host '=== Incident assessment ==='
[pscustomobject]@{Classification='UNCLEAN_SHUTDOWN_INDICATED';RootCause='UNKNOWN';Next='Correlate hypervisor, hardware, update and crash evidence';Source='SIMULATED'} | Format-List | Out-Host
Write-Host 'DEMO 050: PASS'
