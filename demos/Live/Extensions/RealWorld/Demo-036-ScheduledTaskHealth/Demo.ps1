#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Now=[datetime]'2026-01-02T08:00:00'
$Expected=$Now.Date.AddHours(2)
$Tasks=@(
    [pscustomobject]@{Name='Backup';LastRun=$Expected;Code=0;Running=$false}
    [pscustomobject]@{Name='Export';LastRun=$Expected;Code=1;Running=$false}
    [pscustomobject]@{Name='Replication';LastRun=$Expected.AddDays(-1);Code=0;Running=$false}
    [pscustomobject]@{Name='NewTask';LastRun=$null;Code=0;Running=$false}
    [pscustomobject]@{Name='Active';LastRun=$Expected;Code=267009;Running=$true}
)
$Rows=@(foreach($t in $Tasks){
    $Status=if($t.Running){'RUNNING'}elseif($null -eq $t.LastRun){'NEVER'}elseif($t.LastRun -lt $Expected){'MISSED'}elseif($t.LastRun -gt $Now){'UNKNOWN'}elseif($t.Code -eq 0){'SUCCESS'}else{'FAILED'}
    [pscustomobject]@{Name=$t.Name;Expected=$Expected;LastRun=$t.LastRun;LastTaskResult=$t.Code;Status=$Status;Source='SIMULATED'}
})
if (($Rows.Status -join ',') -ne 'SUCCESS,FAILED,MISSED,NEVER,RUNNING') { throw 'Task classification failed' }
$Rows
Write-Host 'DEMO 036: PASS'
