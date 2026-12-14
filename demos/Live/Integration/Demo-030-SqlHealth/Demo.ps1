#Requires -Version 7.6
<#
.SYNOPSIS
    Połącz się tylko z jawnie podaną instancją laboratoryjną i odczytaj wersję oraz stan baz.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not $env:SQLMANIAK_LAB_SQL_INSTANCE) { throw 'Set SQLMANIAK_LAB_SQL_INSTANCE to an approved lab instance' }
if (-not (Get-Command Invoke-Sqlcmd -ErrorAction SilentlyContinue)) { throw 'SqlServer module required' }
Invoke-Sqlcmd -ServerInstance $env:SQLMANIAK_LAB_SQL_INSTANCE -Database master -Encrypt Mandatory -ConnectionTimeout 5 -QueryTimeout 10 -ErrorAction Stop -Query "SELECT SERVERPROPERTY('ProductVersion') AS ProductVersion; SELECT name,state_desc FROM sys.databases;" -OutputAs DataTables
