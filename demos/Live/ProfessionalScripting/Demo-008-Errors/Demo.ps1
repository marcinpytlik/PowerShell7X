#Requires -Version 7.6
<#
.SYNOPSIS
    Porównaj błąd nieterminujący i terminujący; pokaż finally.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$missing = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
Get-Item -LiteralPath $missing -ErrorAction SilentlyContinue -ErrorVariable captured
"Captured errors: $($captured.Count)"
try { Get-Item -LiteralPath $missing -ErrorAction Stop }
catch { $_.Exception.GetType().FullName; $_.FullyQualifiedErrorId }
finally { Write-Host 'finally executed' }
