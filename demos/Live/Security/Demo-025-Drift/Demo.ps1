#Requires -Version 7.6
<#
.SYNOPSIS
    Porównaj baseline konfiguracji z bieżącym stanem i wskaż zmianę.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$baseline=[ordered]@{ Port=1433; Encryption=$true; MaxConnections=100 }
$current=[ordered]@{ Port=1433; Encryption=$false; MaxConnections=150 }
foreach ($key in $baseline.Keys) {
    [pscustomobject]@{ Setting=$key; Expected=$baseline[$key]; Actual=$current[$key]; Drift=($baseline[$key] -ne $current[$key]) }
}
