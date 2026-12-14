#Requires -Version 7.6
[CmdletBinding()]
param([switch]$PassThru)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not $IsWindows) { throw 'Windows required' }

$OS = Get-CimInstance Win32_OperatingSystem
$Total = [double]$OS.TotalVisibleMemorySize
$Free = [double]$OS.FreePhysicalMemory
if ($Total -le 0 -or $Free -lt 0 -or $Free -gt $Total) { throw 'Invalid memory counters' }
$Report = [pscustomobject]@{
    OS = [pscustomobject]@{ Caption = $OS.Caption; Version = $OS.Version; LastBoot = $OS.LastBootUpTime }
    Memory = [pscustomobject]@{
        TotalGiB = [Math]::Round($Total / 1MB, 2)
        FreeGiB = [Math]::Round($Free / 1MB, 2)
        UsedPercent = [Math]::Round(100 * ($Total - $Free) / $Total, 2)
    }
    CPU = @(Get-CimInstance Win32_Processor | ForEach-Object {
        [pscustomobject]@{ Name = $_.Name; LogicalProcessors = $_.NumberOfLogicalProcessors; LoadPercent = $_.LoadPercentage }
    })
    Disks = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object {
        [pscustomobject]@{
            Drive = $_.DeviceID
            SizeGiB = if ($null -ne $_.Size) { [Math]::Round($_.Size / 1GB, 2) }
            FreeGiB = if ($null -ne $_.FreeSpace) { [Math]::Round($_.FreeSpace / 1GB, 2) }
            FreePercent = if ($_.Size -gt 0 -and $null -ne $_.FreeSpace) { [Math]::Round(100 * $_.FreeSpace / $_.Size, 2) }
        }
    })
    Processes = @(Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 5 | ForEach-Object {
        [pscustomobject]@{ Name = $_.Name; Id = $_.Id; WorkingSetMiB = [Math]::Round($_.WorkingSet64 / 1MB, 2) }
    })
}
if ($PassThru) { return $Report }
foreach ($Section in 'OS', 'Memory', 'CPU', 'Disks', 'Processes') {
    Write-Host "`n=== $Section ==="
    $Report.$Section | Format-Table -AutoSize | Out-Host
}
