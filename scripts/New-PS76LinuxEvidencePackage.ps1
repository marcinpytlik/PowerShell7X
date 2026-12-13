#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][string]$ImageReference,[string]$MatrixPath,[string]$OutputRoot)
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'New-ProfileEvidencePackage.ps1') -ProfileId PS76_LINUX @PSBoundParameters
