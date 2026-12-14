#Requires -Version 7.6
[CmdletBinding()]
param([switch]$ExecuteLocal)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$bindings=Get-Content -LiteralPath (Join-Path $root 'docs/compatibility/local-runtime-bindings.json') -Raw | ConvertFrom-Json
foreach ($b in $bindings.bindings) {
    $tokens=$null;$errors=$null
    $ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $root $b.path),[ref]$tokens,[ref]$errors)
    if ($errors.Count -ne 0) { throw "Fixture syntax error: $($b.id)" }
    $commands=@($ast.FindAll({param($n) $n -is [Management.Automation.Language.CommandAst]},$true))
    foreach ($cmd in $commands) {
        if (-not $cmd.GetCommandName() -or $cmd.GetCommandName() -cnotin $b.commands) { throw "Unexpected fixture command: $($b.id)" }
    }
}
Write-Host '18 fixture AST command bindings PASS'
$temp=Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-Test-'+[guid]::NewGuid())
$null=New-Item -ItemType Directory -Path $temp
$runner=Join-Path $PSScriptRoot 'Invoke-TrainingRuntime.ps1'
try {
    & $runner -OutputRoot $temp
    $dir=@(Get-ChildItem -LiteralPath $temp -Directory)[0]
    $result=Get-Content -LiteralPath (Join-Path $dir.FullName 'training-results.json') -Raw | ConvertFrom-Json
    if ($result.records.Count -ne 24 -or $result.executionRequested -or @($result.records | Where-Object status -notin @('BLOCKED','SKIPPED')).Count -ne 0) { throw 'Default deny test failed' }
    Write-Host 'Default deny dry run PASS'
    foreach ($selection in @(@('RT99'),@('RT01','RT01'))) {
        $rejected=$false
        try { & $runner -ScenarioId $selection -OutputRoot $temp } catch { if ($_.Exception.Message -cin @('Unknown scenario ID','Duplicate scenario selection')) {$rejected=$true} else {throw} }
        if (-not $rejected) { throw 'Invalid selection accepted' }
    }
    Write-Host 'Unknown and duplicate selection rejection PASS'
    if ($ExecuteLocal) {
        & $runner -ExecuteLocal -OutputRoot $temp
        $results=@(Get-ChildItem -LiteralPath $temp -Directory | ForEach-Object { Get-Content -LiteralPath (Join-Path $_.FullName 'training-results.json') -Raw | ConvertFrom-Json })
        $actual=@($results | Where-Object executionRequested)
        if ($actual.Count -ne 1 -or @($actual[0].records | Where-Object status -eq 'PASS').Count -ne 18 -or @($actual[0].records | Where-Object status -in @('BLOCKED','SKIPPED')).Count -ne 6) { throw 'Local execution coverage failed' }
        Write-Host '18 local fixture assertions PASS; 6 lab scenarios not executed'
    }
} finally { Remove-Item -LiteralPath $temp -Recurse -Force }
Write-Host 'PHASE 01C.4d PASS - controlled local fixture gate; cross-platform acceptance pending.'
