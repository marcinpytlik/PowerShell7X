#Requires -Version 7.6
<#
.SYNOPSIS
    Porównaj 20 operacji I/O z limitami współbieżności 2, 5, 10, 20.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$items=1..20
$seq=Measure-Command { $items | ForEach-Object { Start-Sleep -Seconds 1 } }
foreach ($limit in 2,5,10,20) {
    $par=Measure-Command { $items | ForEach-Object -Parallel { Start-Sleep -Seconds 1 } -ThrottleLimit $limit }
    [pscustomobject]@{ Throttle=$limit; SequentialSec=$seq.TotalSeconds; ParallelSec=$par.TotalSeconds; Speedup=$seq.TotalSeconds/$par.TotalSeconds }
}
