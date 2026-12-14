#Requires -Version 7.6
<#
.SYNOPSIS
    Sprawdź podpis pliku systemowego i pliku bez podpisu; opcjonalny podpis wymaga certyfikatu testowego.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$lab = Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-' + [guid]::NewGuid())
[void](New-Item -ItemType Directory -Path $lab)
try {
    if (-not $IsWindows) { throw 'Windows Authenticode required' }
    $file=Join-Path $lab 'unsigned.ps1'
    Set-Content -LiteralPath $file -Value 'Write-Output 42'
    Get-AuthenticodeSignature -FilePath $file | Select-Object Path,Status,StatusMessage
    Get-AuthenticodeSignature -FilePath (Join-Path $PSHOME 'pwsh.exe') | Select-Object Path,Status,StatusMessage
} finally {
    Remove-Item -LiteralPath $lab -Recurse -Force
}
