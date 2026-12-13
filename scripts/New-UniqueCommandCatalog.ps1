#Requires -Version 7.0
[CmdletBinding()]
param([string]$InputPath,[string]$OutputPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/FileSystemPath.psm1') -ErrorAction Stop
if (-not $InputPath) { $InputPath = Join-Path $root 'artifacts/phase-01c1b/normalized-inventory.json' }
if (-not $OutputPath) { $OutputPath = Join-Path $root 'artifacts/phase-01c2a/unique-command-catalog.json' }
$InputPath = Resolve-InventoryPath $InputPath
$OutputPath = Resolve-InventoryPath $OutputPath
if ($InputPath -ieq $OutputPath) { throw 'Refusing to overwrite input' }
$n = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json
$m = Get-Content -LiteralPath (Join-Path $root 'docs/audit/upstream-inventory.json') -Raw | ConvertFrom-Json
if ($n.schemaVersion -ne 1 -or $n.upstreamCommit -cne $m.upstream.commit -or $n.groups.Count -ne $n.statistics.groups) { throw 'Invalid normalized baseline' }
$index = [System.Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
foreach ($source in $m.files) { $index.Add($source.path,$source) }
$catalog = @(for ($i=0; $i -lt $n.groups.Count; $i++) {
    $g = $n.groups[$i]
    if (-not $index.ContainsKey($g.path) -or $index[$g.path].blobSha -cne $g.blobSha -or $g.line -lt 1 -or $g.runtime -cne 'NOT_TESTED') { throw 'Invalid source group' }
    [pscustomobject]@{key=$g.canonicalName.ToLowerInvariant();groupIndex=$i;group=$g}
} )
$entries = @( $catalog | Group-Object key | Sort-Object Name | ForEach-Object {
    $items = @($_.Group)
    $refs = @(foreach ($item in $items) {
        $g = $item.group
        [pscustomobject]@{groupIndex=$item.groupIndex;path=$g.path;line=$g.line;blobSha=$g.blobSha;module=$index[$g.path].module;confidence=$g.confidence;rawIndices=@($g.rawIndices)}
    })
    $records = @(foreach ($item in $items) {
        foreach ($j in $item.group.rawIndices) {
            if ($j -lt 0 -or $j -ge $n.records.Count) { throw 'Invalid raw index' }
            $n.records[$j]
        }
    })
    $names = @($records.originalName | Sort-Object -Unique)
    $hints = @($records.moduleHint | Where-Object { $_ } | Sort-Object -Unique)
    $ast = @($refs | Where-Object confidence -CEQ 'AST_CANDIDATE').Count
    $lex = @($refs | Where-Object confidence -CEQ 'LEXICAL_CANDIDATE').Count
    $review = @($refs | Where-Object confidence -CEQ 'REVIEW_REQUIRED').Count
    if ($ast+$lex+$review -ne $refs.Count) { throw 'Unknown confidence' }
    [pscustomobject]@{key=$_.Name;canonicalName=$items[0].group.canonicalName;originalNames=$names;moduleHints=$hints;sourceModules=@($refs.module | Sort-Object -Unique);groupCount=$refs.Count;astGroups=$ast;lexicalGroups=$lex;reviewGroups=$review;classification='NOT_CLASSIFIED';runtime='NOT_TESTED';references=$refs}
})
$result = [ordered]@{schemaVersion=1;upstreamCommit=$n.upstreamCommit;normalizedSha256=(Get-FileHash -LiteralPath $InputPath -Algorithm SHA256).Hash;statistics=[ordered]@{uniqueNames=$entries.Count;groups=$n.groups.Count;candidateNames=@($entries | Where-Object { $_.astGroups + $_.lexicalGroups -gt 0 }).Count;reviewOnlyNames=@($entries | Where-Object { $_.astGroups + $_.lexicalGroups -eq 0 }).Count};commands=$entries}
$null = New-Item -ItemType Directory -Path (Split-Path -Parent $OutputPath) -Force
$result | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $OutputPath -Encoding utf8
Write-Host "UNIQUE CATALOG — $($entries.Count) names, $($n.groups.Count) groups, $($result.statistics.reviewOnlyNames) review-only names; runtime NOT_TESTED."
Write-Host "Report: $OutputPath"
