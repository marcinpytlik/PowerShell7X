#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Baseline=@('0.0.0.0:1433','127.0.0.1:8080')
$Listeners=@(
    [pscustomobject]@{Address='0.0.0.0';Port=1433;Process='sqlservr'}
    [pscustomobject]@{Address='127.0.0.1';Port=8080;Process='dotnet'}
    [pscustomobject]@{Address='0.0.0.0';Port=8443;Process='LabWeb'}
)
$Rows=@(foreach($l in $Listeners){[pscustomobject]@{LocalAddress=$l.Address;LocalPort=$l.Port;ProcessName=$l.Process;Status=$(if(('{0}:{1}' -f $l.Address,$l.Port) -in $Baseline){'APPROVED'}else{'NEW'});Source='SIMULATED'}})
if (@($Rows|Where-Object Status -eq NEW).Count -ne 1) { throw 'Port drift assertion failed' }
$Rows
Write-Host 'DEMO 046: PASS'
