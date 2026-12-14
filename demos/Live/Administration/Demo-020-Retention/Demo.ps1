#Requires -Version 7.6
<#
.SYNOPSIS
    Utwórz dwa pliki testowe, ustaw wiek i usuń wyłącznie stary plik po symulacji.
.NOTES
    Duration: 6 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$lab = Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-' + [guid]::NewGuid())
[void](New-Item -ItemType Directory -Path $lab)
try {
    $old=Join-Path $lab 'old.log'
    $new=Join-Path $lab 'new.log'
    Set-Content -LiteralPath $old -Value 'old'
    Set-Content -LiteralPath $new -Value 'new'
    (Get-Item -LiteralPath $old).LastWriteTime=(Get-Date).AddDays(-31)
    $expired=Get-ChildItem -LiteralPath $lab -File -Filter '*.log' | Where-Object LastWriteTime -lt (Get-Date).AddDays(-30)
    $expired | Remove-Item -WhatIf
    $expired | Remove-Item -Confirm:$false
    Get-ChildItem -LiteralPath $lab
} finally {
    Remove-Item -LiteralPath $lab -Recurse -Force
}
