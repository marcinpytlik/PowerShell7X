#Requires -Version 7.0
[CmdletBinding()]
param([string]$InputPath,[string]$OutputPath,[string]$CsvPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/FileSystemPath.psm1') -ErrorAction Stop
if (-not $InputPath) { $InputPath = Join-Path $root 'artifacts/phase-01c2b/classified-command-catalog.json' }
if (-not $OutputPath) { $OutputPath = Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
if (-not $CsvPath) { $CsvPath = [IO.Path]::ChangeExtension((Resolve-InventoryPath $OutputPath),'.csv') }
$InputPath = Resolve-InventoryPath $InputPath
$OutputPath = Resolve-InventoryPath $OutputPath
$CsvPath = Resolve-InventoryPath $CsvPath
if ($InputPath -ieq $OutputPath -or $InputPath -ieq $CsvPath -or $OutputPath -ieq $CsvPath) { throw 'Report paths must differ' }
$rulePath = Join-Path $root 'docs/compatibility/platform-compatibility-rules.json'
$p = Get-Content -LiteralPath $rulePath -Raw | ConvertFrom-Json
$a = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json
$m = Get-Content -LiteralPath (Join-Path $root 'docs/audit/upstream-inventory.json') -Raw | ConvertFrom-Json
if ($a.schemaVersion -ne 1 -or $p.schemaVersion -ne 1 -or $a.upstreamCommit -cne $m.upstream.commit) { throw 'Invalid baseline' }
$allowed = @('NATIVE','MODULE_REQUIRED','WINDOWS_ONLY','COMPATIBILITY_LAYER','EXTERNAL_DEPENDENCY','LAB_SCRIPT','REMOVED','UNSUPPORTED','UNKNOWN')
$index = [Collections.Generic.Dictionary[string,object]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($rule in $p.rules) { $index.Add($rule.name,$rule) }
$review = @($a.commands | Where-Object route -CEQ 'CONTEXT_REVIEW')
$candidates = @($a.commands | Where-Object route -CEQ 'COMPATIBILITY_CANDIDATE')
if ($candidates.Count + $review.Count -ne $a.commands.Count -or $p.profiles.Count -ne 3) { throw 'Invalid coverage' }
$rows = @(foreach ($entry in $candidates) {
    foreach ($profile in $p.profiles) {
        $status = 'UNKNOWN'; $basis = 'UNRESOLVED'; $reason = 'No explicit platform rule'; $module = $null
        if ($entry.classification -eq 'SCRIPT') { $status = 'LAB_SCRIPT'; $basis = 'STATIC_CLASSIFICATION'; $reason = 'Script resolution and execution not tested' }
        elseif ($entry.classification -eq 'EXTERNAL_APPLICATION') { $status = 'EXTERNAL_DEPENDENCY'; $basis = 'STATIC_CLASSIFICATION'; $reason = 'Application availability not tested' }
        elseif ($index.ContainsKey($entry.effectiveName)) {
            $rule = $index[$entry.effectiveName]
            $status = $rule.expected.PSObject.Properties[$profile.id].Value
            $basis = 'CURATED_HYPOTHESIS'; $reason = $rule.reason; $module = $rule.module
        }
        if ($status -cnotin $allowed) { throw 'Invalid compatibility status' }
        [pscustomobject]@{key=$entry.key;canonicalName=$entry.canonicalName;effectiveName=$entry.effectiveName;platform=$profile.id;expectedAvailability=$status;basis=$basis;reason=$reason;requiredModule=$module;moduleHints=@($entry.moduleHints);classification=$entry.classification;discovery='NOT_TESTED';execution='NOT_TESTED';groupCount=$entry.groupCount;securityFlags=@($entry.securityFlags)}
    }
})
$result = [ordered]@{schemaVersion=1;upstreamCommit=$a.upstreamCommit;classifiedSha256=(Get-FileHash -LiteralPath $InputPath).Hash;rulesSha256=(Get-FileHash -LiteralPath $rulePath).Hash;profiles=@($p.profiles);statistics=[ordered]@{names=$a.commands.Count;candidates=$candidates.Count;contextReview=$review.Count;cells=$rows.Count;unknownCells=@($rows | Where-Object expectedAvailability -CEQ 'UNKNOWN').Count};matrix=$rows;contextReview=$review;sourceCatalog=@($a.commands)}
foreach ($path in @($OutputPath,$CsvPath)) { $null = New-Item -ItemType Directory -Path (Split-Path -Parent $path) -Force }
$result | ConvertTo-Json -Depth 16 | Set-Content -LiteralPath $OutputPath -Encoding utf8
$rows | Select-Object key,canonicalName,effectiveName,platform,expectedAvailability,basis,reason,requiredModule,classification,discovery,execution,groupCount,@{n='moduleHints';e={$_.moduleHints -join ';'}},@{n='securityFlags';e={$_.securityFlags -join ';'}} | Export-Csv -LiteralPath $CsvPath -NoTypeInformation -Encoding utf8
Write-Host "MATRIX — $($candidates.Count) candidates, $($rows.Count) cells, $($result.statistics.unknownCells) unknown, $($review.Count) context review; runtime NOT_TESTED."
