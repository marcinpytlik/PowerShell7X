#Requires -Version 7.0
[CmdletBinding()]
param([string]$InputPath,[string]$OutputPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/FileSystemPath.psm1') -ErrorAction Stop
if (-not $InputPath) { $InputPath = Join-Path $root 'artifacts/phase-01c2a/unique-command-catalog.json' }
if (-not $OutputPath) { $OutputPath = Join-Path $root 'artifacts/phase-01c2b/classified-command-catalog.json' }
$InputPath = Resolve-InventoryPath $InputPath
$OutputPath = Resolve-InventoryPath $OutputPath
if ($InputPath -ieq $OutputPath) { throw 'Refusing to overwrite input' }
$a = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json
$m = Get-Content -LiteralPath (Join-Path $root 'docs/audit/upstream-inventory.json') -Raw | ConvertFrom-Json
$rulePath = Join-Path $root 'docs/compatibility/command-classification-rules.json'
$p = Get-Content -LiteralPath $rulePath -Raw | ConvertFrom-Json
if ($a.schemaVersion -ne 1 -or $p.schemaVersion -ne 1 -or $a.upstreamCommit -cne $m.upstream.commit -or $a.commands.Count -ne $a.statistics.uniqueNames) { throw 'Invalid baseline' }
$registry = [System.Collections.Generic.Dictionary[string,object]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($rule in $p.rules) { $registry.Add($rule.key,$rule) }
$entries = @(foreach ($entry in $a.commands) {
    $type = 'UNKNOWN'; $reason = 'No static rule'; $target = $entry.canonicalName
    $basis = 'UNRESOLVED'
    if ($registry.ContainsKey($entry.key)) {
        $rule = $registry[$entry.key]
        $type = $rule.type; $reason = $rule.reason; $basis = 'CURATED_HYPOTHESIS'
        if ($rule.target) { $target = $rule.target }
    } elseif ($entry.astGroups + $entry.lexicalGroups -gt 0) {
        $type = 'COMMAND_CANDIDATE'; $reason = 'Inherited static candidate evidence'; $basis = 'INVENTORY_HEURISTIC'
    }
    $hints = @($entry.moduleHints | Where-Object { $_ -notin @('.','..') })
    $flags = @($p.securityFlags | Where-Object { $_.name -ieq $target } | ForEach-Object flag | Sort-Object -Unique)
    $route = if ($type -in @('MODULE_NAME','OBJECT_PROPERTY','CONFIGURATION_VALUE','TECHNICAL_TERM','FALSE_POSITIVE_CANDIDATE','UNKNOWN')) {'CONTEXT_REVIEW'} else {'COMPATIBILITY_CANDIDATE'}
    [pscustomobject]@{key=$entry.key;canonicalName=$entry.canonicalName;effectiveName=$target;originalNames=@($entry.originalNames);originalModuleHints=@($entry.moduleHints);moduleHints=$hints;sourceModules=@($entry.sourceModules);groupCount=$entry.groupCount;astGroups=$entry.astGroups;lexicalGroups=$entry.lexicalGroups;reviewGroups=$entry.reviewGroups;classification=$type;classificationBasis=$basis;reason=$reason;route=$route;securityFlags=$flags;runtime='NOT_TESTED';references=@($entry.references)}
})
$result = [ordered]@{schemaVersion=1;upstreamCommit=$a.upstreamCommit;catalogSha256=(Get-FileHash -LiteralPath $InputPath).Hash;rulesSha256=(Get-FileHash -LiteralPath $rulePath).Hash;statistics=[ordered]@{names=$entries.Count;groups=$a.statistics.groups;compatibilityCandidates=@($entries | Where-Object route -EQ 'COMPATIBILITY_CANDIDATE').Count;contextReview=@($entries | Where-Object route -EQ 'CONTEXT_REVIEW').Count;securityFlagged=@($entries | Where-Object {$_.securityFlags.Count -gt 0}).Count};commands=$entries}
$null = New-Item -ItemType Directory -Path (Split-Path -Parent $OutputPath) -Force
$result | ConvertTo-Json -Depth 14 | Set-Content -LiteralPath $OutputPath -Encoding utf8
Write-Host "CLASSIFICATION — $($entries.Count) names, $($result.statistics.compatibilityCandidates) compatibility candidates, $($result.statistics.contextReview) context review, $($result.statistics.securityFlagged) security flagged; runtime NOT_TESTED."
