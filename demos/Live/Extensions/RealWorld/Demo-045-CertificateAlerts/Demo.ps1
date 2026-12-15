#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Now=[datetime]'2026-01-01'
$Certs=@(
    [pscustomobject]@{Name='Expired';NotBefore=$Now.AddDays(-100);NotAfter=$Now.AddDays(-1)}
    [pscustomobject]@{Name='RenewSoon';NotBefore=$Now.AddDays(-100);NotAfter=$Now.AddDays(15)}
    [pscustomobject]@{Name='Healthy';NotBefore=$Now.AddDays(-10);NotAfter=$Now.AddDays(90)}
    [pscustomobject]@{Name='Future';NotBefore=$Now.AddDays(1);NotAfter=$Now.AddDays(90)}
)
$Rows=@(foreach($c in $Certs){[pscustomobject]@{Name=$c.Name;DaysLeft=[math]::Floor(($c.NotAfter-$Now).TotalDays);Status=$(if($c.NotAfter -le $Now){'EXPIRED'}elseif($c.NotBefore -gt $Now){'NOT_YET_VALID'}elseif($c.NotAfter -le $Now.AddDays(30)){'RENEW_SOON'}else{'OK'});Source='SIMULATED'}})
if (@($Rows|Where-Object Status -ne OK).Count -ne 3) { throw 'Certificate alert assertion failed' }
$Rows
Write-Host 'DEMO 045: PASS'
