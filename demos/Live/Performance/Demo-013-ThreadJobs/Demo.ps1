#Requires -Version 7.6
<#
.SYNOPSIS
    Porównaj proces, typ obiektu i narzut Start-Job oraz Start-ThreadJob.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not (Get-Command Start-ThreadJob -ErrorAction SilentlyContinue)) { throw 'ThreadJob module required' }
foreach ($command in 'Start-Job','Start-ThreadJob') {
    $watch=[Diagnostics.Stopwatch]::StartNew()
    $job=& $command -ScriptBlock { Get-Process -Id $PID }
    try {
        $job | Wait-Job | Out-Null
        $result=Receive-Job -Job $job -ErrorAction Stop
        [pscustomobject]@{ Command=$command; ParentPID=$PID; WorkerPID=$result.Id; Type=$result.PSTypeNames[0]; Ms=$watch.ElapsedMilliseconds }
    } finally { Remove-Job -Job $job -Force }
}
