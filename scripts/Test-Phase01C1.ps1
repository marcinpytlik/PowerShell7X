#Requires -Version 7.0
[CmdletBinding()]
param([Parameter(Mandatory)][string]$UpstreamPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$m = Get-Content -LiteralPath (Join-Path $root 'docs/audit/upstream-inventory.json') -Raw | ConvertFrom-Json
$expected = @($m.files | Where-Object kind -In @('lab','answer-key','demo-asset','lab-asset'))
$temp = Join-Path ([IO.Path]::GetTempPath()) ("PowerShell7X-" + [guid]::NewGuid())
try {
    $one = Join-Path $temp 'one.json'; $two = Join-Path $temp 'two.json'
    & (Join-Path $PSScriptRoot 'New-CommandInventory.ps1') -UpstreamPath $UpstreamPath -OutputPath $one
    & (Join-Path $PSScriptRoot 'New-CommandInventory.ps1') -UpstreamPath $UpstreamPath -OutputPath $two
    if ((Get-FileHash $one).Hash -cne (Get-FileHash $two).Hash) { throw 'Non-deterministic inventory' }
    $a = Get-Content -LiteralPath $one -Raw | ConvertFrom-Json
    if ($a.upstreamCommit -cne $m.upstream.commit -or $a.coverage.Count -ne 93 -or $expected.Count -ne 93) { throw 'Coverage/baseline mismatch' }
    $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $index = @{}
    foreach ($row in $a.coverage) {
        $e = @($expected | Where-Object path -CEQ $row.path)
        if (-not $seen.Add($row.path) -or $e.Count -ne 1 -or $e[0].blobSha -cne $row.blobSha) { throw "Invalid source $($row.path)" }
        $index[$row.path] = $row
    }
    foreach ($hit in $a.occurrences) {
        if (-not $seen.Contains($hit.path) -or $hit.blobSha -cne $index[$hit.path].blobSha -or $hit.line -lt 1 -or $hit.runtime -cne 'NOT_TESTED' -or $hit.method -cnotin @('AST','LEXICAL')) { throw 'Invalid occurrence' }
    }
    foreach ($name in @('Get-WmiObject','Get-CimInstance','Connect-MgGraph','Register-ScheduledJob','Get-EventLog')) {
        if ($a.occurrences.name -notcontains $name) { throw "Expected candidate missing: $name" }
    }
    Write-Host "PHASE 01C.1 PASS — 93 sources, $($a.occurrences.Count) candidates, deterministic output; runtime NOT_TESTED."
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
