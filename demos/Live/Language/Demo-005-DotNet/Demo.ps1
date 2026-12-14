#Requires -Version 7.6
<#
.SYNOPSIS
    Użyj klas .NET do haszowania, kodowania oraz pomiaru czasu.
.NOTES
    Duration: 6 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$bytes = [Text.Encoding]::UTF8.GetBytes('PowerShell')
[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes))
[Convert]::ToBase64String($bytes)
[System.Diagnostics.Stopwatch]::Frequency
