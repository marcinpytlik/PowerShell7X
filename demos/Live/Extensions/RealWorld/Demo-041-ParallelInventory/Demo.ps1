#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Targets=@('LAB01','LAB02','LAB03','LAB04')
$Rows=@($Targets | ForEach-Object -Parallel {
    $Name=$_
    try {
        Start-Sleep -Milliseconds 200
        if ($Name -eq 'LAB03') { throw 'Simulated unreachable host' }
        [pscustomobject]@{HostName=$Name;Status='OK';FreeGiB=100;Error=$null;Source='SIMULATED'}
    } catch { [pscustomobject]@{HostName=$Name;Status='FAILED';FreeGiB=$null;Error=$_.Exception.Message;Source='SIMULATED'} }
} -ThrottleLimit 2 | Sort-Object HostName)
if ($Rows.Count -ne 4 -or @($Rows|Where-Object Status -eq OK).Count -ne 3 -or @($Rows|Where-Object Status -eq FAILED).Count -ne 1) { throw 'Inventory assertion failed' }
$Rows
Write-Host 'DEMO 041: PASS'
