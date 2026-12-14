#Requires -Version 7.6
<#
.SYNOPSIS
    Zapisz zdarzenia JSON Lines i odczytaj tylko błędy.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$lab = Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-' + [guid]::NewGuid())
[void](New-Item -ItemType Directory -Path $lab)
try {
    $log=Join-Path $lab 'events.jsonl'
    foreach ($level in 'INFO','ERROR','INFO') {
        [pscustomobject]@{ Utc=[datetime]::UtcNow.ToString('o'); Level=$level; Operation='Demo' } |
            ConvertTo-Json -Compress | Add-Content -LiteralPath $log
    }
    Get-Content -LiteralPath $log | ForEach-Object { ConvertFrom-Json $_ } | Where-Object Level -eq 'ERROR'
} finally {
    Remove-Item -LiteralPath $lab -Recurse -Force
}
