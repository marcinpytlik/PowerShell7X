#Requires -Version 7.6
<#
.SYNOPSIS
    Porównaj null, pusty tekst i warunki; pokaż operator łańcuchowy.
.NOTES
    Duration: 5 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$value = $null
$value ?? 'default'
$value ??= 'assigned'
$value
${value}?.Length
$true ? 'yes' : 'no'
Write-Output 'first' && Write-Output 'second'
'' ?? 'not used'
