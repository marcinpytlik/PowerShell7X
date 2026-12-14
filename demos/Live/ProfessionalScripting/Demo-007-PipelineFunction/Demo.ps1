#Requires -Version 7.6
<#
.SYNOPSIS
    Prześledź begin/process/end/clean oraz sprzątanie przy przerwaniu pipeline.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
function ConvertTo-LabMetric {
    [CmdletBinding()]
    param([Parameter(ValueFromPipeline)][int]$Value)
    begin { $count=0; Write-Host 'begin' }
    process { $count++; [pscustomobject]@{ Value=$Value; Square=$Value*$Value } }
    end { Write-Host "end: $count" }
    clean { Write-Host 'clean' }
}
1..5 | ConvertTo-LabMetric
1..5 | ConvertTo-LabMetric | Select-Object -First 1
