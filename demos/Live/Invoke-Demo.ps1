#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][ValidatePattern('^\d{3}$')][string]$Id)
$ErrorActionPreference='Stop'
$catalog=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'catalog.json') -Raw | ConvertFrom-Json
$demo=@($catalog | Where-Object id -eq $Id)
if ($demo.Count -ne 1) { throw "Unknown demo: $Id" }
$exe=Join-Path $PSHOME $(if ($IsWindows) {'pwsh.exe'} else {'pwsh'})
& $exe -NoProfile -File (Join-Path $PSScriptRoot $demo[0].path)
if ($LASTEXITCODE -ne 0) { throw "Demo failed: $LASTEXITCODE" }
