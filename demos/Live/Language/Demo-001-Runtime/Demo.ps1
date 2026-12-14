#Requires -Version 7.6
<#
.SYNOPSIS
    Porównaj edycję, runtime i platformę; opcjonalnie uruchom Windows PowerShell 5.1.
.NOTES
    Duration: 5 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$PSVersionTable
[System.Runtime.InteropServices.RuntimeInformation]::FrameworkDescription
if ($IsWindows -and (Get-Command powershell.exe -ErrorAction SilentlyContinue)) {
    & powershell.exe -NoProfile -Command '$PSVersionTable'
}
