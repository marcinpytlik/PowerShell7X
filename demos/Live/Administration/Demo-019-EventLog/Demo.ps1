#Requires -Version 7.6
<#
.SYNOPSIS
    Filtruj lokalny dziennik System po czasie i grupuj zdarzenia.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not $IsWindows) { throw 'Windows required' }
try {
    $events=Get-WinEvent -FilterHashtable @{ LogName='System'; StartTime=(Get-Date).AddDays(-1) } -MaxEvents 200
    $events | Group-Object Id | Sort-Object Count -Descending | Select-Object -First 10 Count,Name
} catch {
    if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { Write-Host 'No matching events' } else { throw }
}
