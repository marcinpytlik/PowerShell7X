#Requires -Version 7.6
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$LiteralPath,
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedSHA256,
    [ValidateRange(1,65535)][int]$Port=15444
)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'SQLManiak.IBMMQ.psd1') -Force
Import-IBMMQLibrary -LiteralPath $LiteralPath -ExpectedSHA256 $ExpectedSHA256 | Out-Null
$credential=Get-Credential -UserName app -Message 'Isolated SQLManiak MQ lab password'
if ($null -eq $credential -or $credential.UserName -cne 'app') { throw 'Expected lab app credentials.' }
$argsMq=@{HostName='127.0.0.1';Port=$Port;QueueManager='SQLMANIAK.QM';Channel='DEV.APP.SVRCONN';Security='InsecureLoopback';Credential=$credential}
$result=Test-IBMMQConnection @argsMq
$result | Format-List
if ($result.Status -ne 'ConnectionTestPassed' -or $result.Cleanup -ne 'Disconnected') { throw 'Connect/disconnect failed.' }
# One deliberately invalid password, against this isolated lab only.
$argsMq.Credential=[pscredential]::new('app',(ConvertTo-SecureString ([guid]::NewGuid().ToString('N')) -AsPlainText -Force))
$rejected=$false
try {
    Test-IBMMQConnection @argsMq | Out-Null
}
catch {
    if ($_.Exception.Message -notmatch 'ReasonCode=2035(?:\D|$)') { throw }
    $rejected=$true
}
if (-not $rejected) { throw 'Invalid lab credentials were not rejected; check CONNAUTH/CHLAUTH.' }
Write-Output 'IBMMQ-02 LIVE LOOPBACK: PASS (connect, disconnect, invalid credential rejected; TLS not tested)'
