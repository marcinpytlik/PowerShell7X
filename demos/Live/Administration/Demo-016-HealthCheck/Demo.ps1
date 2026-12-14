#Requires -Version 7.6
<#
.SYNOPSIS
    Odczytaj podstawowe metryki Windows i zaprezentuj raport procesów i dysków.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not $IsWindows) { throw 'Windows required' }
Get-CimInstance Win32_OperatingSystem | Select-Object Caption,TotalVisibleMemorySize,FreePhysicalMemory
Get-CimInstance Win32_Processor | Select-Object Name,LoadPercentage
Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Select-Object DeviceID,Size,FreeSpace
Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 5 Name,Id,WorkingSet64
