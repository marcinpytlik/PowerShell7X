#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Allowed=@('S-1-5-21-1-2-3-500','S-1-5-21-1-2-3-1001')
$Actual=@('S-1-5-21-1-2-3-500','S-1-5-21-1-2-3-1002')
$Rows=@(foreach($sid in @($Allowed+$Actual | Sort-Object -Unique)){
    [pscustomobject]@{SID=$sid;Status=$(if($sid -in $Allowed -and $sid -in $Actual){'APPROVED'}elseif($sid -in $Actual){'UNEXPECTED'}else{'MISSING'});Source='SIMULATED'}
})
if (@($Rows|Where-Object Status -eq UNEXPECTED).Count -ne 1 -or @($Rows|Where-Object Status -eq MISSING).Count -ne 1) { throw 'Membership audit failed' }
$Rows
Write-Host 'DEMO 043: PASS'
