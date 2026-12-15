#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Evidence=@(
    [pscustomobject]@{Point='Client';Layer='DNS';Result='PASS'}
    [pscustomobject]@{Point='Client';Layer='TCP';Result='TIMEOUT'}
    [pscustomobject]@{Point='Server';Layer='TCP';Result='PASS'}
    [pscustomobject]@{Point='Client';Layer='TLS';Result='NOT_TESTED'}
)
$ClientTcp=($Evidence|Where-Object {$_.Point -eq 'Client' -and $_.Layer -eq 'TCP'}).Result
$ServerTcp=($Evidence|Where-Object {$_.Point -eq 'Server' -and $_.Layer -eq 'TCP'}).Result
$Hypothesis=if($ClientTcp -eq 'TIMEOUT' -and $ServerTcp -eq 'PASS'){'NETWORK_PATH_OR_FILTERING'}else{'UNKNOWN'}
if ($Hypothesis -ne 'NETWORK_PATH_OR_FILTERING') { throw 'Incident fixture failed' }
Write-Host '=== Evidence ==='
$Evidence | Format-Table -AutoSize | Out-Host
Write-Host '=== Incident assessment ==='
[pscustomobject]@{Hypothesis=$Hypothesis;RootCause='UNKNOWN';Next='Compare client/server firewall and routing evidence';Source='SIMULATED'} | Format-List | Out-Host
Write-Host 'DEMO 048: PASS'
