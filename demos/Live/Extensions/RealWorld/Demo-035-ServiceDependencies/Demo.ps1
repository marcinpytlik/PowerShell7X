#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Services=@(
    [pscustomobject]@{Name='Database';Status='Stopped';DependsOn=@()}
    [pscustomobject]@{Name='Network';Status='Running';DependsOn=@()}
    [pscustomobject]@{Name='App';Status='Stopped';DependsOn=@('Database','Network')}
    [pscustomobject]@{Name='Worker';Status='Stopped';DependsOn=@('Network')}
    [pscustomobject]@{Name='UnknownApp';Status='Stopped';DependsOn=@('Missing')}
)
$ByName=@{}; foreach($s in $Services){$ByName[$s.Name]=$s}
$Rows=@(foreach($s in $Services){
    $Missing=@($s.DependsOn | Where-Object { -not $ByName.ContainsKey($_) })
    $Stopped=@($s.DependsOn | Where-Object { $ByName.ContainsKey($_) -and $ByName[$_].Status -ne 'Running' })
    [pscustomobject]@{Name=$s.Name;Status=$s.Status;DependencyStatus=$(if($Stopped.Count){'BLOCKED'}elseif($Missing.Count){'UNKNOWN'}else{'READY'});Details=(@($Stopped)+@($Missing)) -join ', ';Source='SIMULATED'}
})
if (($Rows|Where-Object Name -eq App).DependencyStatus -ne 'BLOCKED' -or ($Rows|Where-Object Name -eq Worker).DependencyStatus -ne 'READY' -or ($Rows|Where-Object Name -eq UnknownApp).DependencyStatus -ne 'UNKNOWN') { throw 'Dependency assertion failed' }
$Rows
Write-Host 'DEMO 035: PASS'
