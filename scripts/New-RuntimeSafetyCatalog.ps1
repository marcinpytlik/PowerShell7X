#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][string]$AcceptancePath,[string]$MatrixPath,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/RuntimeSafety.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/EvidencePackage.psm1') -Force
if (-not $MatrixPath) { $MatrixPath=Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
$policyPath=Join-Path $root 'docs/compatibility/runtime-safety-rules.json'
$manifestPath=Join-Path $AcceptancePath 'acceptance-manifest.json'
$mh=(Get-FileHash -LiteralPath $MatrixPath).Hash
$ah=(Get-FileHash -LiteralPath $manifestPath).Hash
$ph=(Get-FileHash -LiteralPath $policyPath).Hash
$manifest=Read-EvidenceJson $manifestPath
$expected=@('acceptance-report.json','compatibility-audit.md','reconciled-matrix.csv','reconciled-matrix.json','reconciliation-summary.csv')
$seen=@{}
if ($manifest.schemaVersion -ne 1 -or $manifest.phase -cne '01C.3i' -or $manifest.files.Count -ne 5) { throw 'Invalid discovery acceptance manifest' }
foreach ($entry in $manifest.files) {
    if ($entry.name -cnotin $expected -or $seen.ContainsKey($entry.name)) { throw 'Invalid discovery acceptance filename' }
    $seen.Add($entry.name,$true)
    $path=Join-Path $AcceptancePath $entry.name
    if ((Get-FileHash -LiteralPath $path).Hash -cne $entry.sha256 -or (Get-Item -LiteralPath $path).Length -ne $entry.bytes) { throw 'Discovery acceptance integrity mismatch' }
}
$a=Read-EvidenceJson (Join-Path $AcceptancePath 'acceptance-report.json')
$m=Read-EvidenceJson $MatrixPath
if ($a.status -cne 'PASS' -or $a.scope -cne 'DISCOVERY_ONLY' -or $a.execution -cne 'NOT_TESTED' -or $a.matrixSha256 -cne $mh -or $a.upstreamCommit -cne $m.upstreamCommit -or $m.matrix.Count -ne 564 -or $m.sourceCatalog.Count -ne 229 -or $m.contextReview.Count -ne 41) { throw 'Safety baseline mismatch' }
$policy=Read-EvidenceJson $policyPath
$index=New-RuntimeSafetyIndex $policy
$candidates=@($m.sourceCatalog | Where-Object route -CEQ 'COMPATIBILITY_CANDIDATE')
if ($candidates.Count -ne 188) { throw 'Safety candidate coverage mismatch' }
$keys=@{}
$rows=@(foreach ($candidate in $candidates) {
    $keys.Add($candidate.key,$true)
    $matches=@($m.matrix | Where-Object key -CEQ $candidate.key)
    if ($matches.Count -ne 3 -or @($matches.platform | Sort-Object -Unique).Count -ne 3 -or @($matches | Where-Object { $_.effectiveName -cne $candidate.effectiveName -or $_.execution -cne 'NOT_TESTED' }).Count -ne 0) { throw 'Safety matrix identity mismatch' }
    Get-RuntimeSafetyClassification $candidate $index
})
$stats=@(foreach ($id in @('S0','S1','S2','S3','S4','S5','S6','S7','SX')) { [pscustomobject]@{riskClass=$id;count=@($rows | Where-Object riskClass -CEQ $id).Count} })
if (@($rows | Where-Object { $_.approval -cne 'DENIED' -or $_.execution -cne 'NOT_TESTED' }).Count -ne 0) { throw 'Safety default deny violated' }
foreach ($entry in $manifest.files) { if ((Get-FileHash -LiteralPath (Join-Path $AcceptancePath $entry.name)).Hash -cne $entry.sha256) { throw 'Acceptance payload changed' } }
if ((Get-FileHash -LiteralPath $MatrixPath).Hash -cne $mh -or (Get-FileHash -LiteralPath $manifestPath).Hash -cne $ah -or (Get-FileHash -LiteralPath $policyPath).Hash -cne $ph) { throw 'Safety input changed' }
$result=[ordered]@{schemaVersion=1;mode=$policy.mode;executionPolicy='DENY_ALL';upstreamCommit=$m.upstreamCommit;matrixSha256=$mh;acceptanceManifestSha256=$ah;safetyRulesSha256=$ph;statistics=[ordered]@{candidates=188;denied=188;contextReview=41;byRiskClass=$stats};commands=$rows;contextReview=$m.contextReview}
if (-not $OutputRoot) { $OutputRoot=Join-Path $root 'artifacts/phase-01c4b' }
$out=Join-Path ($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputRoot)) ([guid]::NewGuid().ToString())
$null=New-Item -ItemType Directory -Path $out
Write-EvidenceJson (Join-Path $out 'runtime-safety-catalog.json') $result
$rows | Select-Object key,canonicalName,effectiveName,riskClass,riskCategory,sideEffects,dependency,privilege,basis,approval,execution,@{n='securityFlags';e={$_.securityFlags -join ';'}} | Export-Csv -LiteralPath (Join-Path $out 'runtime-safety-catalog.csv') -NoTypeInformation -Encoding utf8
$stats | Export-Csv -LiteralPath (Join-Path $out 'runtime-safety-summary.csv') -NoTypeInformation -Encoding utf8
Write-Host 'PHASE 01C.4b CATALOG PASS - 188 candidates, 188 denied, 41 context review; execution NOT_TESTED.'
Write-Host "Output: $out"
