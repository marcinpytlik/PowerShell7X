#Requires -Version 7.6
<#
.SYNOPSIS
    Pokaż kod wyjścia procesu potomnego i integrację błędu z try/catch.
.NOTES
    Duration: 6 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$exe=Join-Path $PSHOME $(if ($IsWindows) {'pwsh.exe'} else {'pwsh'})
$PSNativeCommandUseErrorActionPreference=$false
& $exe -NoProfile -Command 'exit 7'
"Exit code: $LASTEXITCODE"
$PSNativeCommandUseErrorActionPreference=$true
try { & $exe -NoProfile -Command 'exit 7' }
catch { $_.Exception.Message }
if (Get-Command git -ErrorAction SilentlyContinue) { git --version }
if (Get-Command docker -ErrorAction SilentlyContinue) { docker --version }
