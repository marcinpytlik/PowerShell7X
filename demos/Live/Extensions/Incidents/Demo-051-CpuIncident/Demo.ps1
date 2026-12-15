#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Samples=@(
    [pscustomobject]@{Name='LabWorker';PID=100;StartBefore='A';StartAfter='A';CpuBefore=10;CpuAfter=18}
    [pscustomobject]@{Name='ReusedPID';PID=101;StartBefore='A';StartAfter='B';CpuBefore=3;CpuAfter=1}
)
$Seconds=5;$LogicalCpu=4
$Rows=@(foreach($s in $Samples){$Valid=$s.StartBefore -eq $s.StartAfter -and $s.CpuAfter -ge $s.CpuBefore;[pscustomobject]@{Name=$s.Name;PID=$s.PID;CpuPercent=$(if($Valid){100*($s.CpuAfter-$s.CpuBefore)/$Seconds/$LogicalCpu});Status=$(if($Valid){'MEASURED'}else{'UNKNOWN'});Source='SIMULATED'}})
if ($Rows[0].CpuPercent -ne 40 -or $Rows[1].Status -ne 'UNKNOWN') { throw 'CPU incident assertion failed' }
$Rows
Write-Host 'DEMO 051: PASS'
