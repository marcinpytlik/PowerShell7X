#Requires -Version 7.6
<#
.SYNOPSIS
    Pokaż ograniczoną pulę runspace i jawne zwalnianie zasobów.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$pool=[runspacefactory]::CreateRunspacePool(1,3)
$workers=[Collections.Generic.List[object]]::new()
try {
    $pool.Open()
    foreach ($n in 1..6) {
        $ps=[powershell]::Create()
        try {
            $ps.RunspacePool=$pool
            [void]$ps.AddScript('param($n) Start-Sleep -Milliseconds 300; $n*$n').AddArgument($n)
            $workers.Add([pscustomobject]@{ PS=$ps; Handle=$ps.BeginInvoke() })
        } catch { $ps.Dispose(); throw }
    }
    foreach ($worker in $workers) {
        $worker.PS.EndInvoke($worker.Handle)
        if ($worker.PS.HadErrors) { throw 'Worker failed' }
    }
} finally {
    foreach ($worker in $workers) { $worker.PS.Dispose() }
    $pool.Dispose()
}
