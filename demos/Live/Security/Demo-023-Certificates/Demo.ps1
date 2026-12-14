#Requires -Version 7.6
<#
.SYNOPSIS
    Odczytaj magazyn certyfikatów Windows i sprawdź terminy ważności.
.NOTES
    Duration: 6 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not $IsWindows) { throw 'Windows certificate provider required' }
Get-ChildItem Cert:\CurrentUser\My | Select-Object Subject,Thumbprint,NotAfter,@{n='DaysLeft';e={ [math]::Floor(($_.NotAfter-(Get-Date)).TotalDays) }}
Get-ChildItem Cert:\LocalMachine\Root | Where-Object NotAfter -lt (Get-Date).AddDays(30) | Select-Object -First 10 Subject,NotAfter
