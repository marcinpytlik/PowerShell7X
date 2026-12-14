#Requires -Version 7.6
<#
.SYNOPSIS
    Wykryj dodanie, modyfikację i usunięcie plików na podstawie SHA256.
.NOTES
    Duration: 6 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$lab = Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-' + [guid]::NewGuid())
[void](New-Item -ItemType Directory -Path $lab)
try {
    function Get-LabHash {
        Get-ChildItem -LiteralPath $lab -File | ForEach-Object {
            [pscustomobject]@{ Name=$_.Name; Hash=(Get-FileHash -LiteralPath $_.FullName).Hash }
        }
    }
    Set-Content (Join-Path $lab 'a.txt') 'before'
    Set-Content (Join-Path $lab 'b.txt') 'remove'
    $baseline=@(Get-LabHash)
    Set-Content (Join-Path $lab 'a.txt') 'after'
    Remove-Item -LiteralPath (Join-Path $lab 'b.txt')
    Set-Content (Join-Path $lab 'c.txt') 'added'
    $current=@(Get-LabHash)
    foreach ($name in (@($baseline.Name)+@($current.Name) | Sort-Object -Unique)) {
        $before=$baseline | Where-Object Name -eq $name
        $after=$current | Where-Object Name -eq $name
        [pscustomobject]@{ Name=$name; Status=if (-not $before) {'Added'} elseif (-not $after) {'Removed'} elseif ($before.Hash -ne $after.Hash) {'Modified'} else {'Unchanged'} }
    }
} finally {
    Remove-Item -LiteralPath $lab -Recurse -Force
}
