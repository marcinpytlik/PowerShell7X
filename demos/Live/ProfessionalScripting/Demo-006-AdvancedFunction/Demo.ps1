#Requires -Version 7.6
<#
.SYNOPSIS
    Zademonstruj walidację, parametry i wynik obiektowy.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
function Get-StorageEstimate {
    [CmdletBinding()]
    param([Parameter(Mandatory)][ValidateRange(1,10000)][int]$DailyGB,
          [ValidateRange(1,365)][int]$Days=30)
    [pscustomobject]@{ DailyGB=$DailyGB; Days=$Days; TotalGB=$DailyGB*$Days }
}
Get-StorageEstimate -DailyGB 25
try { Get-StorageEstimate -DailyGB 0 } catch { $_.Exception.Message }
