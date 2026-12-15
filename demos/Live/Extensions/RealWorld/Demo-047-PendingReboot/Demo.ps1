#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Hosts=@(
    [pscustomobject]@{Name='LAB-A';CBS=$true;WU=$false;Rename=$false}
    [pscustomobject]@{Name='LAB-B';CBS=$false;WU=$false;Rename=$false}
    [pscustomobject]@{Name='LAB-C';CBS=$null;WU=$false;Rename=$false}
)
$Rows=@(foreach($h in $Hosts){$Signals=@($h.CBS,$h.WU,$h.Rename);[pscustomobject]@{Name=$h.Name;CBS=$h.CBS;WindowsUpdate=$h.WU;PendingRename=$h.Rename;Status=$(if($true -in $Signals){'PENDING'}elseif($null -in $Signals){'UNKNOWN'}else{'NOT_DETECTED'});Source='SIMULATED'}})
if (($Rows.Status -join ',') -ne 'PENDING,NOT_DETECTED,UNKNOWN') { throw 'Reboot assertion failed' }
$Rows
Write-Host 'DEMO 047: PASS'
