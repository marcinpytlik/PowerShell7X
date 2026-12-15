#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Required=@('KB1000001','KB1000002')
$Installed=@('KB1000001','KB1000003')
$Rows=@(foreach($kb in $Required){[pscustomobject]@{HotFixID=$kb;Status=$(if($kb -in $Installed){'PRESENT'}else{'NOT_IN_INVENTORY'});Source='SIMULATED'}})
if (($Rows.Status -join ',') -ne 'PRESENT,NOT_IN_INVENTORY') { throw 'Update audit assertion failed' }
$Rows
Write-Host 'DEMO 037: PASS'
