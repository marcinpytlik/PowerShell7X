#Requires -Version 7.6
<#
.SYNOPSIS
    Wygeneruj raport HTML procesów i pokaż jego lokalny podgląd tekstowy.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$lab = Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-' + [guid]::NewGuid())
[void](New-Item -ItemType Directory -Path $lab)
try {
    $report=Join-Path $lab 'report.html'
    Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 10 Name,Id,WorkingSet64 |
        ConvertTo-Html -Title 'Process report' | Set-Content -LiteralPath $report
    Get-Content -LiteralPath $report -TotalCount 15
    Get-Item -LiteralPath $report | Select-Object Name,Length
} finally {
    Remove-Item -LiteralPath $lab -Recurse -Force
}
