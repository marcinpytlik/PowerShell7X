#Requires -Version 7.6
[CmdletBinding()]
param(
    [ValidateRange(1,168)][int]$Hours = 24,
    [ValidateRange(1,2000)][int]$MaxEvents = 200,
    [switch]$PassThru
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not $IsWindows) { throw 'Windows required' }

$End = Get-Date
$Start = $End.AddHours(-$Hours)
$Events = @()
try {
    $Events = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; StartTime = $Start; EndTime = $End } -MaxEvents $MaxEvents)
}
catch {
    if ($_.FullyQualifiedErrorId -notlike 'NoMatchingEventsFound*') { throw }
}
$Groups = @($Events | Group-Object -Property ProviderName, Id | ForEach-Object {
    [pscustomobject]@{ ProviderName = $_.Group[0].ProviderName; EventId = $_.Group[0].Id; Count = $_.Count }
} | Sort-Object Count -Descending)
$Levels = @($Events | Group-Object Level | ForEach-Object {
    [pscustomobject]@{ Level = $_.Group[0].Level; LevelName = $_.Group[0].LevelDisplayName; Count = $_.Count }
} | Sort-Object Level)
$Report = [pscustomobject]@{
    Log = 'System'; Start = $Start; End = $End; MaxEvents = $MaxEvents
    SampleCount = $Events.Count; LimitReached = ($Events.Count -eq $MaxEvents)
    Groups = $Groups; Levels = $Levels
}
if ($PassThru) { return $Report }
Write-Host '=== SAMPLE SUMMARY ==='
$Report | Select-Object Log, Start, End, MaxEvents, SampleCount, LimitReached | Format-List | Out-Host
Write-Host '=== TOP 10 PROVIDER + EVENT ID ==='
$Groups | Select-Object -First 10 | Format-Table -AutoSize | Out-Host
Write-Host '=== LEVELS ==='
$Levels | Format-Table -AutoSize | Out-Host
if ($Report.LimitReached) { Write-Warning 'Sample limit reached; counts do not represent the entire time window.' }
