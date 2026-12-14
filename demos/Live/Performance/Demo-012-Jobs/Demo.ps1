#Requires -Version 7.6
<#
.SYNOPSIS
    Uruchom zadanie w innym procesie, odbierz wynik i usuń job.
.NOTES
    Duration: 6 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$job=Start-Job -ScriptBlock { [pscustomobject]@{ PID=$PID; Result=42 } }
try { $job | Wait-Job | Out-Null; Receive-Job -Job $job -ErrorAction Stop }
finally { Remove-Job -Job $job -Force }
