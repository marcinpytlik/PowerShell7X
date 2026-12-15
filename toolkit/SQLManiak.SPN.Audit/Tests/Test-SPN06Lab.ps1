#Requires -Version 7.6
[CmdletBinding()]
param(
    [Parameter(Mandatory)][switch] $RunAuthorizedLab,
    [Parameter(Mandatory)][string] $Server,
    [Parameter(Mandatory)][string] $SearchBase,
    [Parameter(Mandatory)][string] $KnownAccount,
    [Parameter(Mandatory)][string] $MissingAccount,
    [Parameter(Mandatory)][string] $DeniedAccount,
    [Parameter(Mandatory)][string] $DeniedSearchBase,
    [Parameter(Mandatory)][string] $MissingDnsFqdn,
    [Parameter(Mandatory)][string] $DnsServer,
    [Parameter(Mandatory)][string] $TcpHostLabel,
    [Parameter(Mandatory)][string] $TcpIPAddress,
    [Parameter(Mandatory)][ValidateRange(1,65535)][int] $TcpPort,
    [Parameter(Mandatory)][ValidateSet('Timeout','Refused')][string] $ExpectedTcpOutcome
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not $RunAuthorizedLab -or -not $IsWindows) { throw 'Explicit authorization and Windows AD lab required.' }
foreach ($value in @($Server,$SearchBase,$KnownAccount,$MissingAccount,$DeniedAccount,$DeniedSearchBase,$MissingDnsFqdn,$DnsServer,$TcpHostLabel,$TcpIPAddress)) {
    if ([string]::IsNullOrWhiteSpace($value)) { throw 'Lab parameters must be explicit and nonblank.' }
}
if ($KnownAccount -eq $MissingAccount -or $KnownAccount -eq $DeniedAccount -or $MissingAccount -eq $DeniedAccount) {
    throw 'Use distinct known, missing and restricted lab accounts.'
}
if ($Server -notmatch '\A[A-Za-z0-9][A-Za-z0-9.-]*\z' -or
    $MissingDnsFqdn -notmatch '\A[A-Za-z0-9][A-Za-z0-9.-]{0,252}\z' -or
    -not $MissingDnsFqdn.TrimEnd('.').Contains('.') -or
    $TcpHostLabel -notmatch '\A[A-Za-z0-9][A-Za-z0-9.-]{0,252}\z') {
    throw 'Use valid explicit lab host names.'
}
[System.Net.IPAddress] $parsed = $null
if (-not [System.Net.IPAddress]::TryParse($TcpIPAddress, [ref] $parsed)) { throw 'Use a literal approved TCP IP.' }

Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'SQLManiak.SPN.Audit.psd1') -Force
$known = Get-SqlManiakSpnInventory -Account $KnownAccount -Server $Server -SearchBase $SearchBase
if ($known.ReadStatus -ne 'Observed' -or $known.SpnReadStatus -ne 'ValuesReturned') { throw 'LAB known account did not return visible SPNs.' }
Write-Output 'LAB known account: PASS'

$missing = Get-SqlManiakSpnInventory -Account $MissingAccount -Server $Server -SearchBase $SearchBase
if ($missing.ReadStatus -ne 'Unknown' -or $missing.Reason -ne 'NoVisibleMatch') { throw 'LAB missing account outcome mismatch.' }
Write-Output 'LAB no visible account: PASS'

$denied = Get-SqlManiakSpnInventory -Account $DeniedAccount -Server $Server -SearchBase $DeniedSearchBase
if ($denied.ReadStatus -ne 'Error' -or $denied.Reason -ne 'AccessDenied') {
    throw 'LAB explicit permission denial not observed; hidden objects do not prove ACL denial.'
}
Write-Output 'LAB explicit AD permission denial: PASS'

$dns = Resolve-SqlManiakSpnHost -HostName $MissingDnsFqdn -DnsServer $DnsServer -Live
if ($dns.Status -notin @('Error','NotObserved') -or $dns.Reason -notin @('DnsQueryFailed','NoAddressOrAliasAnswer')) {
    throw 'LAB negative DNS query outcome mismatch.'
}
Write-Output 'LAB negative DNS observation: PASS'

$tcp = Test-SqlManiakSpnEndpoint -HostName $TcpHostLabel -IPAddress $TcpIPAddress -Port $TcpPort -TimeoutMilliseconds 1000 -Live
if ($ExpectedTcpOutcome -eq 'Timeout' -and ($tcp.Status -ne 'Unknown' -or $tcp.Reason -ne 'TimeoutOrCanceled')) {
    throw 'LAB TCP timeout not observed.'
}
if ($ExpectedTcpOutcome -eq 'Refused' -and ($tcp.Status -ne 'NotObserved' -or $tcp.Reason -ne 'ConnectionRefused')) {
    throw 'LAB TCP refusal not observed.'
}
Write-Output ('LAB TCP {0}: PASS' -f $ExpectedTcpOutcome)
Write-Output 'SPN-06 LAB: PASS (one authorized run; no AD modification)'
