#Requires -Version 7.0
[CmdletBinding()]
param([string]$InputPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/FileSystemPath.psm1') -ErrorAction Stop
if (-not $InputPath) { $InputPath = Join-Path $root 'artifacts/phase-01c1b/normalized-inventory.json' }
$InputPath = Resolve-InventoryPath $InputPath
$n = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json
$hash = (Get-FileHash -LiteralPath $InputPath).Hash
$temp = Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-' + [guid]::NewGuid())
try {
    $one = Join-Path $temp 'one.json'; $two = Join-Path $temp 'two.json'
    & (Join-Path $PSScriptRoot 'New-UniqueCommandCatalog.ps1') -InputPath $InputPath -OutputPath $one
    & (Join-Path $PSScriptRoot 'New-UniqueCommandCatalog.ps1') -InputPath $InputPath -OutputPath $two
    $a = Get-Content -LiteralPath $one -Raw | ConvertFrom-Json
    if ((Get-FileHash $one).Hash -cne (Get-FileHash $two).Hash -or (Get-FileHash $InputPath).Hash -cne $hash -or $a.normalizedSha256 -cne $hash) { throw 'Determinism or input integrity failed' }
    $keys = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $seen = [System.Collections.Generic.HashSet[int]]::new()
    foreach ($entry in $a.commands) {
        if (-not $keys.Add($entry.key) -or $entry.key -cne $entry.canonicalName.ToLowerInvariant() -or $entry.runtime -cne 'NOT_TESTED' -or $entry.classification -cne 'NOT_CLASSIFIED') { throw 'Invalid catalog identity' }
        if ($entry.groupCount -ne $entry.references.Count -or $entry.groupCount -ne ($entry.astGroups+$entry.lexicalGroups+$entry.reviewGroups)) { throw 'Invalid catalog count' }
        foreach ($ref in $entry.references) {
            $i = [int]$ref.groupIndex
            if ($i -lt 0 -or $i -ge $n.groups.Count -or -not $seen.Add($i)) { throw 'Invalid or duplicate group reference' }
            $g = $n.groups[$i]
            if ($g.canonicalName.ToLowerInvariant() -cne $entry.key -or $g.path -cne $ref.path -or $g.line -ne $ref.line -or $g.blobSha -cne $ref.blobSha -or $g.confidence -cne $ref.confidence -or ($g.rawIndices -join ',') -cne ($ref.rawIndices -join ',')) { throw 'Trace mismatch' }
        }
        foreach ($confidence in @('AST_CANDIDATE','LEXICAL_CANDIDATE','REVIEW_REQUIRED')) {
            $count = @($entry.references | Where-Object confidence -CEQ $confidence).Count
            $expected = switch ($confidence) { AST_CANDIDATE {$entry.astGroups} LEXICAL_CANDIDATE {$entry.lexicalGroups} REVIEW_REQUIRED {$entry.reviewGroups} }
            if ($count -ne $expected) { throw 'Confidence count mismatch' }
        }
    }
    if ($seen.Count -ne $n.groups.Count -or $a.statistics.groups -ne $n.groups.Count -or $a.statistics.uniqueNames -ne $keys.Count -or $a.statistics.candidateNames+$a.statistics.reviewOnlyNames -ne $keys.Count) { throw 'Coverage mismatch' }
    foreach ($name in @('get-wmiobject','get-ciminstance','connect-mggraph','where-object','get-eventlog')) {
        if (-not $keys.Contains($name)) { throw "Missing known candidate: $name" }
    }
    Write-Host "PHASE 01C.2a PASS — $($keys.Count) unique names, $($seen.Count) groups preserved, deterministic; runtime NOT_TESTED."
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
