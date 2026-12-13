#Requires -Version 7.0
[CmdletBinding()]
param([string]$InputPath,[string]$OutputPath,[string]$CsvPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/FileSystemPath.psm1') -ErrorAction Stop
if (-not $InputPath) { $InputPath = Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
if (-not $OutputPath) { $OutputPath = Join-Path $root 'artifacts/phase-01c2d/modernization-backlog.json' }
$InputPath = Resolve-InventoryPath $InputPath
$OutputPath = Resolve-InventoryPath $OutputPath
if (-not $CsvPath) { $CsvPath = [IO.Path]::ChangeExtension($OutputPath,'.csv') }
$CsvPath = Resolve-InventoryPath $CsvPath
if ($InputPath -ieq $OutputPath -or $InputPath -ieq $CsvPath -or $OutputPath -ieq $CsvPath) { throw 'Report paths must differ' }
$rulePath = Join-Path $root 'docs/compatibility/replacement-rules.json'
$p = Get-Content -LiteralPath $rulePath -Raw | ConvertFrom-Json
$a = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json
$m = Get-Content -LiteralPath (Join-Path $root 'docs/audit/upstream-inventory.json') -Raw | ConvertFrom-Json
if ($a.schemaVersion -ne 1 -or $p.schemaVersion -ne 1 -or $a.upstreamCommit -cne $m.upstream.commit) { throw 'Invalid baseline' }
$index = [Collections.Generic.Dictionary[string,object]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($rule in $p.rules) { $index.Add(($rule.name+'|'+$rule.platform),$rule) }
$source = @{}; foreach ($entry in $a.sourceCatalog) { $source.Add($entry.key,$entry) }
$issues = @($a.matrix | Where-Object expectedAvailability -In @('REMOVED','UNSUPPORTED','COMPATIBILITY_LAYER','WINDOWS_ONLY'))
$items = @(foreach ($row in $issues) {
    $id = $row.key+'|'+$row.platform
    $lookup = $row.effectiveName+'|'+$row.platform
    $rule = $null
    if ($index.ContainsKey($lookup)) { $rule = $index[$lookup] }
    $entry = $source[$row.key]
    [pscustomobject]@{
        id=$id; key=$row.key; canonicalName=$row.canonicalName; effectiveName=$row.effectiveName; platform=$row.platform
        expectedAvailability=$row.expectedAvailability; priority=if ($null -ne $rule) {$rule.priority} else {'P2'}
        strategy=if ($null -ne $rule) {$rule.strategy} else {'INVESTIGATE'}
        replacement=if ($null -ne $rule) {$rule.replacement} else {$null}
        dependency=if ($null -ne $rule) {$rule.dependency} else {$row.requiredModule}
        risk=if ($null -ne $rule) {$rule.risk} else {'No curated migration rule'}
        validation=if ($null -ne $rule) {$rule.validation} else {'Establish supported replacement and test'}
        groupCount=$row.groupCount; securityFlags=@($row.securityFlags); references=@($entry.references)
        status='PROPOSED'; runtime='NOT_TESTED'
    }
})
$items = @($items | Sort-Object priority,platform,key)
$unknown = @($a.matrix | Where-Object expectedAvailability -CEQ 'UNKNOWN')
$dependencies = @($a.matrix | Where-Object expectedAvailability -In @('MODULE_REQUIRED','EXTERNAL_DEPENDENCY','LAB_SCRIPT'))
$covered = [Collections.Generic.HashSet[int]]::new()
foreach ($item in $items) { foreach ($ref in $item.references) { $null = $covered.Add([int]$ref.groupIndex) } }
$result = [ordered]@{
    schemaVersion=1; upstreamCommit=$a.upstreamCommit; matrixSha256=(Get-FileHash -LiteralPath $InputPath).Hash
    rulesSha256=(Get-FileHash -LiteralPath $rulePath).Hash
    statistics=[ordered]@{items=$items.Count;priority1=@($items | Where-Object priority -EQ 'P1').Count;priority2=@($items | Where-Object priority -EQ 'P2').Count;uniqueAffectedGroups=$covered.Count;unknownCells=$unknown.Count;dependencyCells=$dependencies.Count;contextReview=$a.contextReview.Count}
    backlog=$items; unknownCells=$unknown; dependencyCells=$dependencies; contextReview=@($a.contextReview); sourceCatalog=@($a.sourceCatalog)
}
foreach ($path in @($OutputPath,$CsvPath)) { $null = New-Item -ItemType Directory -Path (Split-Path -Parent $path) -Force }
$result | ConvertTo-Json -Depth 16 | Set-Content -LiteralPath $OutputPath -Encoding utf8
$items | Select-Object id,canonicalName,effectiveName,platform,expectedAvailability,priority,strategy,replacement,dependency,risk,validation,groupCount,status,runtime | Export-Csv -LiteralPath $CsvPath -NoTypeInformation -Encoding utf8
Write-Host "MODERNIZATION — $($items.Count) items, $($result.statistics.priority1) P1, $($result.statistics.priority2) P2, $($unknown.Count) unknown cells retained; runtime NOT_TESTED."
