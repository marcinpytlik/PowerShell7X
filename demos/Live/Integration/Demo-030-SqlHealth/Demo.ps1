#Requires -Version 7.6
<#
.SYNOPSIS
    Read SQL Server version and visible database states on an approved lab instance.
.NOTES
    Duration: 7 minutes. No database or server configuration changes.
#>
[CmdletBinding()]
param(
    [string]$ServerInstance = $env:SQLMANIAK_LAB_SQL_INSTANCE,
    [ValidateNotNullOrEmpty()][string]$Database = 'master',
    [PSCredential]$Credential,
    [switch]$TrustLabCertificate
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

if ([string]::IsNullOrWhiteSpace($ServerInstance)) {
    throw 'Specify an approved lab instance explicitly.'
}
if ($TrustLabCertificate -and $ServerInstance -notmatch '^(tcp:)?127\.0\.0\.1,\d+$') {
    throw 'The certificate trust exception is restricted to an explicit IPv4 loopback TCP endpoint.'
}
if (-not (Get-Command Invoke-Sqlcmd -ErrorAction SilentlyContinue)) {
    throw 'SqlServer module required.'
}

$SqlParams = @{
    ServerInstance         = $ServerInstance
    Database               = $Database
    Encrypt                = 'Mandatory'
    TrustServerCertificate = [bool]$TrustLabCertificate
    ConnectionTimeout      = 5
    QueryTimeout           = 10
    ErrorAction            = 'Stop'
    AbortOnError           = $true
}
if ($null -ne $Credential) {
    $SqlParams.Credential = $Credential
}
if ($TrustLabCertificate) {
    Write-Warning 'LAB ONLY: encrypted transport without server certificate validation.'
}

$Query = @'
SET NOCOUNT ON;
SELECT
    CAST(SERVERPROPERTY('ProductVersion') AS nvarchar(128)) AS ProductVersion,
    CAST(SERVERPROPERTY('Edition') AS nvarchar(128)) AS Edition,
    ORIGINAL_LOGIN() AS LoginName,
    DB_NAME() AS DatabaseName,
    CONNECTIONPROPERTY('net_transport') AS NetTransport,
    CONNECTIONPROPERTY('auth_scheme') AS AuthScheme,
    @@SPID AS SessionId;
SELECT name, state_desc, compatibility_level
FROM sys.databases
ORDER BY database_id;
'@

$Tables = @(Invoke-Sqlcmd @SqlParams -Query $Query -OutputAs DataTables)
if ($Tables.Count -ne 2 -or $Tables[0].Rows.Count -ne 1 -or $Tables[1].Rows.Count -lt 1) {
    throw 'Unexpected SQL health check result shape.'
}
Write-Host '=== SQL SERVER / CONNECTION ==='
$Tables[0] | Format-List | Out-Host
Write-Host '=== VISIBLE DATABASES ==='
$Tables[1] | Format-Table -AutoSize | Out-Host
Write-Host 'SQL HEALTH CHECK: PASS'
