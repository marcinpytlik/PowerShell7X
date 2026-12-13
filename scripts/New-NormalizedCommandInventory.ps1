#Requires -Version 7.0
[CmdletBinding()]
param([string]$InputPath,[string]$OutputPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/FileSystemPath.psm1') -ErrorAction Stop
if (-not $InputPath) { $InputPath = Join-Path $root 'artifacts/phase-01c1b/command-inventory.json' }
if (-not $OutputPath) { $OutputPath = Join-Path $root 'artifacts/phase-01c1b/normalized-inventory.json' }
$InputPath = Resolve-InventoryPath $InputPath
$OutputPath = Resolve-InventoryPath $OutputPath
if ($InputPath -ieq $OutputPath) { throw 'Refusing to overwrite raw inventory' }
$raw = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json
$aliasMap = @{
    where='Where-Object'; select='Select-Object'; sort='Sort-Object'; gci='Get-ChildItem'
    gm='Get-Member'; help='Get-Help'; dir='Get-ChildItem'; ls='Get-ChildItem'
    foreach='ForEach-Object'; fl='Format-List'; ft='Format-Table'; fw='Format-Wide'
    gc='Get-Content'; sl='Set-Location'; gcm='Get-Command'; gal='Get-Alias'
    ipmo='Import-Module'; icm='Invoke-Command'; '?'='Where-Object'; '%'='ForEach-Object'
}
$verbs = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($v in Get-Verb) { $null = $verbs.Add($v.Verb) }
# Approved verbs are a heuristic, not evidence that a command exists.
$records = [System.Collections.Generic.List[object]]::new()
for ($i=0; $i -lt $raw.occurrences.Count; $i++) {
    $hit = $raw.occurrences[$i]
    $name = [string]$hit.name
    $canonical = $name
    $class = 'REVIEW_REQUIRED'; $reason = 'UNRESOLVED_NAME'
    if ($name -match '^LON-[A-Z0-9]+$' -or $name -ieq 'Right-click') {
        $class = 'EXCLUDED'; $reason = 'KNOWN_NON_COMMAND'
    } elseif ($aliasMap.ContainsKey($name)) {
        $canonical = $aliasMap[$name]; $class = 'CANDIDATE'; $reason = 'CURATED_ALIAS'
    } elseif ($name -match '^(?:[\w.-]+\\)?([A-Za-z]+)-[A-Za-z0-9]+$' -and $verbs.Contains($Matches[1])) {
        $class = 'CANDIDATE'; $reason = 'APPROVED_VERB_PATTERN'
    } elseif ($hit.method -eq 'AST') {
        $reason = 'AST_UNRESOLVED'
    }
    $records.Add([pscustomobject]@{rawIndex=$i;originalName=$name;canonicalName=$canonical;class=$class;reason=$reason;path=$hit.path;line=$hit.line;blobSha=$hit.blobSha;method=$hit.method;moduleHint=$hit.moduleHint;runtime='NOT_TESTED'})
}
$groups = @($records | Where-Object class -NE 'EXCLUDED' | Group-Object -Property { $_.path + [char]31 + $_.line + [char]31 + $_.canonicalName.ToLowerInvariant() } | ForEach-Object {
    $first = $_.Group[0]
    $methods = @($_.Group.method | Sort-Object -Unique)
    [pscustomobject]@{path=$first.path;line=$first.line;canonicalName=$first.canonicalName;blobSha=$first.blobSha;rawIndices=@($_.Group.rawIndex | Sort-Object);methods=$methods;confidence=if (@($_.Group | Where-Object class -EQ 'CANDIDATE').Count -eq 0) {'REVIEW_REQUIRED'} elseif ($methods -contains 'AST') {'AST_CANDIDATE'} else {'LEXICAL_CANDIDATE'};runtime='NOT_TESTED'}
} | Sort-Object path,line,canonicalName)
$result = [ordered]@{schemaVersion=1;upstreamCommit=$raw.upstreamCommit;rawSha256=(Get-FileHash -LiteralPath $InputPath -Algorithm SHA256).Hash;records=@($records.ToArray());groups=$groups;statistics=[ordered]@{raw=$records.Count;excluded=@($records | Where-Object class -EQ 'EXCLUDED').Count;candidate=@($records | Where-Object class -EQ 'CANDIDATE').Count;review=@($records | Where-Object class -EQ 'REVIEW_REQUIRED').Count;groups=$groups.Count}}
$null = New-Item -ItemType Directory -Path (Split-Path -Parent ([IO.Path]::GetFullPath($OutputPath))) -Force
$result | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $OutputPath -Encoding utf8
Write-Host "NORMALIZATION — raw=$($result.statistics.raw), excluded=$($result.statistics.excluded), candidate=$($result.statistics.candidate), review=$($result.statistics.review), groups=$($result.statistics.groups)."
