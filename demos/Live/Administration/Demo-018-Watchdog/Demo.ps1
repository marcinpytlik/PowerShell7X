#Requires -Version 7.6
[CmdletBinding()]
param([switch]$PassThru)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$Fixtures = @(
    [pscustomobject]@{ Name = 'LabWeb'; Status = 'Running'; ExpectedRunning = $true }
    [pscustomobject]@{ Name = 'LabWorker'; Status = 'Stopped'; ExpectedRunning = $true }
    [pscustomobject]@{ Name = 'LabOptional'; Status = 'Stopped'; ExpectedRunning = $false }
    [pscustomobject]@{ Name = 'LabStarting'; Status = 'StartPending'; ExpectedRunning = $true }
)
$Simulation = @(foreach ($Service in $Fixtures) {
    $Decision = if ($Service.Status -eq 'Running') { 'None' }
    elseif (-not $Service.ExpectedRunning) { 'None' }
    elseif ($Service.Status -eq 'Stopped') { 'Would restart' }
    else { 'Wait and recheck' }
    [pscustomobject]@{ Name = $Service.Name; Status = $Service.Status; ExpectedRunning = $Service.ExpectedRunning; Action = $Decision }
})
$Observed = @()
if ($IsWindows) {
    $Observed = @(Get-Service | Select-Object -First 5 Name, Status, StartType)
}
$Report = [pscustomobject]@{ Simulation = $Simulation; ObservedServices = $Observed; ChangesPerformed = 0 }
if ($PassThru) { return $Report }
Write-Host '=== SIMULATION ONLY ==='
$Simulation | Format-Table -AutoSize | Out-Host
Write-Host '=== REAL SERVICES: READ ONLY ==='
$Observed | Format-Table -AutoSize | Out-Host
Write-Host 'No service changes performed.'
