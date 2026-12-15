#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Before=@{Port=8080;Mode='Production'}
$After=@{Port=8081;Mode='Production'}
$Rows=@(foreach($k in @((@($Before.Keys)+@($After.Keys))|Sort-Object -Unique)){[pscustomobject]@{Setting=$k;Before=$Before[$k];After=$After[$k];Changed=($Before[$k] -ne $After[$k])}})
$Changed=@($Rows|Where-Object Changed)
if ($Changed.Count -ne 1 -or $Changed[0].Setting -ne 'Port') { throw 'Deployment incident assertion failed' }
$Rows
[pscustomobject]@{Hypothesis='CONFIG_DRIFT';RootCause='UNKNOWN';Evidence='Deployment preceded endpoint failure (fixture)';Next='Validate expected port and test approved rollback in LAB';ChangesPerformed=0;Source='SIMULATED'}
Write-Host 'DEMO 052: PASS'
