#Requires -Version 7.0
[CmdletBinding()]
param([string]$InputPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/FileSystemPath.psm1') -ErrorAction Stop
if (-not $InputPath) { $InputPath = Join-Path $root 'artifacts/phase-01c2a/unique-command-catalog.json' }
$InputPath = Resolve-InventoryPath $InputPath
$a = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json
$hash = (Get-FileHash -LiteralPath $InputPath).Hash
$temp = Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-' + [guid]::NewGuid())
try {
    $one = Join-Path $temp 'one.json'; $two = Join-Path $temp 'two.json'
    & (Join-Path $PSScriptRoot 'New-ClassifiedCommandCatalog.ps1') -InputPath $InputPath -OutputPath $one
    & (Join-Path $PSScriptRoot 'New-ClassifiedCommandCatalog.ps1') -InputPath $InputPath -OutputPath $two
    $c = Get-Content -LiteralPath $one -Raw | ConvertFrom-Json
    if ((Get-FileHash $one).Hash -cne (Get-FileHash $two).Hash -or (Get-FileHash $InputPath).Hash -cne $hash -or $c.catalogSha256 -cne $hash) { throw 'Determinism or integrity failed' }
    $map = @{}; foreach ($entry in $a.commands) { $map.Add($entry.key,$entry) }
    $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $groups = 0
    foreach ($entry in $c.commands) {
        if (-not $seen.Add($entry.key) -or -not $map.ContainsKey($entry.key) -or $entry.runtime -cne 'NOT_TESTED') { throw 'Invalid identity' }
        $old = $map[$entry.key]
        if ($entry.groupCount -ne $old.groupCount -or ($entry.references | ConvertTo-Json -Depth 10 -Compress) -cne ($old.references | ConvertTo-Json -Depth 10 -Compress) -or ($entry.originalNames -join '|') -cne ($old.originalNames -join '|')) { throw 'Trace mismatch' }
        if ($entry.moduleHints -contains '.' -or $entry.moduleHints -contains '..') { throw 'Path mistaken for module' }
        if ($entry.route -cnotin @('COMPATIBILITY_CANDIDATE','CONTEXT_REVIEW')) { throw 'Invalid route' }
        $groups += $entry.groupCount
    }
    if ($seen.Count -ne $a.commands.Count -or $groups -ne $a.statistics.groups -or $c.statistics.names -ne $seen.Count -or $c.statistics.groups -ne $groups) { throw 'Coverage mismatch' }
    foreach ($route in @('COMPATIBILITY_CANDIDATE','CONTEXT_REVIEW')) {
        $expected = if ($route -eq 'CONTEXT_REVIEW') {$c.statistics.contextReview} else {$c.statistics.compatibilityCandidates}
        if (@($c.commands | Where-Object route -CEQ $route).Count -ne $expected) { throw 'Route count mismatch' }
    }
    $checks = @{'cd'='Set-Location';'iex'='Invoke-Expression';'irm'='Invoke-RestMethod'}
    foreach ($key in $checks.Keys) {
        $row = @($c.commands | Where-Object key -EQ $key)
        if ($row.Count -ne 1 -or $row[0].classification -cne 'ALIAS' -or $row[0].effectiveName -cne $checks[$key]) { throw "Alias check failed: $key" }
    }
    $iex = @($c.commands | Where-Object key -EQ 'iex')[0]
    if ($iex.securityFlags -notcontains 'DYNAMIC_CODE_REVIEW') { throw 'Security flag missing' }
    foreach ($pair in @(@('.\helloworld.ps1','SCRIPT'),@('notepad','EXTERNAL_APPLICATION'),@('one-to','FALSE_POSITIVE_CANDIDATE'))) {
        $row = @($c.commands | Where-Object key -EQ $pair[0])
        if ($row.Count -ne 1 -or $row[0].classification -cne $pair[1]) { throw "Classification check failed: $($pair[0])" }
    }
    Write-Host "PHASE 01C.2b PASS — $($seen.Count) names, $groups groups preserved; static classification; runtime NOT_TESTED."
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
