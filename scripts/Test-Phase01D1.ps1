#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$inventory=Get-Content -LiteralPath (Join-Path $root 'docs/audit/upstream-inventory.json') -Raw | ConvertFrom-Json -DateKind String
$audit=Get-Content -LiteralPath (Join-Path $root 'docs/security/security-audit.json') -Raw | ConvertFrom-Json -DateKind String
if ($audit.schemaVersion -ne 1 -or $audit.scope -cne 'STATIC_LAB_AND_ANSWER_KEY_REVIEW' -or $audit.upstream.commit -cne $inventory.upstream.commit -or $audit.upstream.tree -cne $inventory.upstream.tree) {throw 'Security baseline mismatch'}
$source=@{}
foreach ($f in $inventory.files | Where-Object kind -in @('lab','answer-key')) {$source.Add($f.path,$f)}
$seen=@{}
foreach ($f in $audit.reviewedFiles) {
    if (-not $source.ContainsKey($f.path) -or $seen.ContainsKey($f.path) -or $source[$f.path].blobSha -cne $f.blobSha -or $source[$f.path].module -cne $f.module -or $source[$f.path].kind -cne $f.kind) {throw 'Reviewed source mismatch'}
    $seen.Add($f.path,$true)
}
if ($seen.Count -ne 24) {throw 'Source coverage mismatch'}
$ids=@{}
foreach ($f in $audit.findings) {
    if ($f.id -cnotmatch '^SEC[0-9]{2}$' -or $ids.ContainsKey($f.id) -or $f.priority -cnotin @('P1','P2') -or $f.status -cne 'PROPOSED' -or $f.execution -cne 'NOT_TESTED' -or -not $source.ContainsKey($f.source.path) -or $source[$f.source.path].blobSha -cne $f.source.blobSha -or $source[$f.source.path].module -cne $f.module -or $f.source.line -lt 1 -or [string]::IsNullOrWhiteSpace($f.observation) -or [string]::IsNullOrWhiteSpace($f.recommendation)) {throw 'Invalid security finding'}
    $ids.Add($f.id,$true)
}
if ($ids.Count -ne 20 -or @($audit.findings.module | Sort-Object -Unique).Count -ne 11) {throw 'Finding coverage mismatch'}
$audit.findings | Group-Object priority | Select-Object Name,Count | Format-Table -AutoSize
Write-Host 'PHASE 01D.1 PASS - 24 traced sources, 20 findings, 11 modules; execution NOT_TESTED.'
