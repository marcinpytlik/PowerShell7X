#Requires -Version 7.6
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$LiteralPath,
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedSHA256
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'SQLManiak.IBMMQ.psd1') -Force

$info = Get-IBMMQClientInfo -LiteralPath $LiteralPath
$info | Format-List
if ($info.SHA256 -ine $ExpectedSHA256) { throw 'Approved hash does not match.' }

$badHash = if ($ExpectedSHA256 -eq ('0' * 64)) { '1' * 64 } else { '0' * 64 }
$rejected = $false
try { Import-IBMMQLibrary -LiteralPath $LiteralPath -ExpectedSHA256 $badHash | Out-Null }
catch {
    if ($_.Exception.Message -notmatch 'SHA256 mismatch') { throw }
    $rejected = $true
}
if (-not $rejected) { throw 'Hash mismatch was not rejected.' }

$result = Import-IBMMQLibrary -LiteralPath $LiteralPath -ExpectedSHA256 $ExpectedSHA256
$result | Format-List
if ($result.Status -ne 'TypesResolved' -or $result.RequiredTypes.Count -ne 5) {
    throw 'Required type resolution failed.'
}

$rejected = $false
try { Import-IBMMQLibrary -LiteralPath $LiteralPath -ExpectedSHA256 $ExpectedSHA256 | Out-Null }
catch {
    if ($_.Exception.Message -notmatch 'already loaded') { throw }
    $rejected = $true
}
if (-not $rejected) { throw 'Second load was not rejected.' }

Write-Output 'IBMMQ-01 CLIENT LOAD: PASS (hash, required types, collision guard; no MQ connection)'
