#Requires -Version 7.6
<#
.SYNOPSIS
    Najpierw symuluj usunięcie pliku testowego, potem wykonaj i zweryfikuj.
.NOTES
    Duration: 6 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$lab = Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-' + [guid]::NewGuid())
[void](New-Item -ItemType Directory -Path $lab)
try {
    function Remove-LabFile {
        [CmdletBinding(SupportsShouldProcess)]
        param([Parameter(Mandatory)][string]$Path)
        if ($PSCmdlet.ShouldProcess($Path,'Remove lab file')) { Remove-Item -LiteralPath $Path }
    }
    $file=Join-Path $lab 'sample.txt'
    Set-Content -LiteralPath $file -Value 'demo'
    Remove-LabFile -Path $file -WhatIf
    Test-Path -LiteralPath $file
    Remove-LabFile -Path $file -Confirm:$false
    Test-Path -LiteralPath $file
} finally {
    Remove-Item -LiteralPath $lab -Recurse -Force
}
