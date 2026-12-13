#Requires -Version 7.0
[CmdletBinding()]
param([string]$NormalizedPath,[string]$DiagnosticsPath)
$root = Split-Path -Parent $PSScriptRoot
if (-not $NormalizedPath) { $NormalizedPath = Join-Path $root 'artifacts/phase-01c1a/normalized-inventory.json' }
if (-not $DiagnosticsPath) { $DiagnosticsPath = Join-Path $root 'artifacts/phase-01c1a/parser-diagnostics.json' }
$n = Get-Content -LiteralPath $NormalizedPath -Raw -ErrorAction Stop | ConvertFrom-Json
$d = Get-Content -LiteralPath $DiagnosticsPath -Raw -ErrorAction Stop | ConvertFrom-Json
$n.statistics | Format-List
$n.groups | Group-Object confidence | Select-Object Name,Count | Format-Table -AutoSize
$d.diagnostics | Select-Object path,line,column,errorId,incompleteInput,classification | Format-Table -AutoSize
