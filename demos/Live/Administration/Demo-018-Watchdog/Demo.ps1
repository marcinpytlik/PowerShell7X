#Requires -Version 7.6
<#
.SYNOPSIS
    Symuluj awarię usługi i decyzję o reakcji bez restartowania prawdziwych usług.
.NOTES
    Duration: 6 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$services=@(
    [pscustomobject]@{ Name='LabWeb'; Status='Running' }
    [pscustomobject]@{ Name='LabWorker'; Status='Stopped' }
)
foreach ($service in $services) {
    [pscustomobject]@{ Name=$service.Name; Status=$service.Status; Action=if ($service.Status -eq 'Stopped') { 'Would restart' } else { 'None' } }
}
if ($IsWindows) { Get-Service | Select-Object -First 5 Name,Status }
