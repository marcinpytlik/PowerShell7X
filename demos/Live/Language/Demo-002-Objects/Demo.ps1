#Requires -Version 7.6
<#
.SYNOPSIS
    Pokaż różnicę między obiektem a tekstem; przejdź od inspekcji do projekcji.
.NOTES
    Duration: 6 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$p = Get-Process -Id $PID
$p | Get-Member
$p | Select-Object Name, Id, WorkingSet64
$p.GetType().FullName
