#Requires -Version 7.6
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$WinPS51PackagePath,
    [Parameter(Mandatory)][string]$PS76WindowsPackagePath,
    [Parameter(Mandatory)][string]$PS76LinuxPackagePath,
    [string]$OutputRoot
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
foreach ($module in @('ProbeEvidence','CommandResolution','EvidencePackage','EvidenceReconciliation')) {
    Import-Module (Join-Path $PSScriptRoot ('Private/'+$module+'.psm1')) -Force
}
$paths=[ordered]@{WINPS51=$WinPS51PackagePath;PS76_WINDOWS=$PS76WindowsPackagePath;PS76_LINUX=$PS76LinuxPackagePath}
$rulePath=Join-Path $root 'docs/compatibility/reconciliation-rules.json'
$policyHash=(Get-FileHash -LiteralPath $rulePath).Hash
$policy=Read-EvidenceJson $rulePath
$rules=New-ReconciliationRuleIndex $policy
$manifests=[ordered]@{}
$reports=@{}; $records=@{}; $resolutions=@{}; $provenance=@()
$matrix=$null; $matrixHash=$null; $upstream=$null; $contractHash=$null
foreach ($profile in @($paths.Keys)) {
    $dir=(Get-Item -LiteralPath $paths[$profile] -ErrorAction Stop).FullName
    $paths[$profile]=$dir
    $null=Assert-ProfilePackage $dir $profile
    $manifestPath=Join-Path $dir 'evidence-manifest.json'
    $manifest=Read-EvidenceJson $manifestPath
    $manifestHash=(Get-FileHash -LiteralPath $manifestPath).Hash
    $currentContractHash=(Get-FileHash -LiteralPath (Join-Path $dir 'contract.json')).Hash
    if ($null -eq $matrix) {
        $matrix=Read-EvidenceJson (Join-Path $dir 'matrix.json')
        $matrixHash=$manifest.matrixSha256
        $upstream=$manifest.upstreamCommit
        $contractHash=$currentContractHash
    }
    if ($manifest.matrixSha256 -cne $matrixHash -or $manifest.upstreamCommit -cne $upstream -or $currentContractHash -cne $contractHash) { throw 'Cross-profile baseline mismatch' }
    $report=Read-EvidenceJson (Join-Path $dir 'evidence.json')
    $reports[$profile]=$report
    $records[$profile]=@{}; $resolutions[$profile]=@{}
    foreach ($record in $report.records) { $records[$profile].Add($record.key,$record) }
    foreach ($row in $report.resolution) { $resolutions[$profile].Add($row.key,$row) }
    $manifests[$profile]=$manifestHash
    $evidenceHash=($manifest.files | Where-Object name -CEQ 'evidence.json').sha256
    $provenance+=@([pscustomobject]@{profileId=$profile;collectorCommit=$manifest.collectorCommit;manifestSha256=$manifestHash;evidenceSha256=$evidenceHash;runId=$manifest.runId;repeatRunId=$manifest.repeatRunId;host=$report.host})
}
$baseline=Read-EvidenceJson (Join-Path $root 'docs/audit/upstream-inventory.json')
if ($matrix.schemaVersion -ne 1 -or $upstream -cne $baseline.upstream.commit -or $matrix.upstreamCommit -cne $upstream -or $matrix.matrix.Count -ne 564 -or $matrix.contextReview.Count -ne 41 -or $matrix.sourceCatalog.Count -ne 229) { throw 'Invalid frozen matrix coverage' }
$catalog=@{}; foreach ($entry in $matrix.sourceCatalog) { $catalog.Add($entry.key,$entry) }
$seen=@{}
$rows=@(foreach ($row in $matrix.matrix) {
    $profile=$row.platform
    $identity=$profile+'|'+$row.key
    if ($profile -cnotin @($paths.Keys) -or $seen.ContainsKey($identity) -or -not $catalog.ContainsKey($row.key) -or -not $records[$profile].ContainsKey($row.key) -or -not $resolutions[$profile].ContainsKey($row.key)) { throw 'Invalid merge identity' }
    $seen.Add($identity,$true)
    $entry=$catalog[$row.key]
    if ($entry.route -cne 'COMPATIBILITY_CANDIDATE' -or $entry.effectiveName -cne $row.effectiveName -or $row.discovery -cne 'NOT_TESTED' -or $row.execution -cne 'NOT_TESTED') { throw 'Invalid static row' }
    $observed=$records[$profile][$row.key]; $resolution=$resolutions[$profile][$row.key]
    $decision=Get-ReconciliationDecision $row $observed $resolution $rules
    [pscustomobject]@{key=$row.key;platform=$profile;canonicalName=$row.canonicalName;effectiveName=$row.effectiveName;expectedAvailability=$row.expectedAvailability;observedDiscovery=$observed.discovery;reconciliation=$decision.classification;flags=$decision.flags;execution='NOT_TESTED';precedence='NOT_EVALUATED';static=$row;observed=$observed;resolution=$resolution;decision=$decision;trace=[ordered]@{sourceKey=$entry.key;manifestSha256=$manifests[$profile];runId=$reports[$profile].runId}}
})
$unknown=@($rows | Where-Object expectedAvailability -CEQ 'UNKNOWN').Count
if ($rows.Count -ne 564 -or $unknown -ne 369) { throw 'Reconciliation coverage mismatch' }
$stats=@(foreach ($profile in $paths.Keys) {
    $subset=@($rows | Where-Object platform -CEQ $profile)
    if ($subset.Count -ne 188) { throw 'Profile coverage mismatch' }
    foreach ($group in @($subset | Group-Object reconciliation | Sort-Object Name)) {
        [pscustomobject]@{profileId=$profile;classification=$group.Name;count=$group.Count}
    }
})
foreach ($profile in $paths.Keys) {
    $null=Assert-ProfilePackage $paths[$profile] $profile
    if ((Get-FileHash -LiteralPath (Join-Path $paths[$profile] 'evidence-manifest.json')).Hash -cne $manifests[$profile]) { throw 'Input package changed' }
}
if ((Get-FileHash -LiteralPath $rulePath).Hash -cne $policyHash) { throw 'Policy changed' }
$result=[ordered]@{schemaVersion=1;mode='DISCOVERY_RECONCILIATION';upstreamCommit=$upstream;matrixSha256=$matrixHash;contractSha256=$contractHash;reconciliationRulesSha256=$policyHash;statistics=[ordered]@{cells=564;staticUnknownCells=$unknown;contextReview=41;sourceIdentities=229;execution='NOT_TESTED';byProfile=$stats};provenance=$provenance;matrix=$rows;contextReview=$matrix.contextReview;sourceCatalog=$matrix.sourceCatalog}
if (-not $OutputRoot) { $OutputRoot=Join-Path $root 'artifacts/phase-01c3h' }
$OutputRoot=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputRoot)
# Always create a new output directory; never replace any source or earlier result.
$out=Join-Path $OutputRoot ([guid]::NewGuid().ToString())
$null=New-Item -ItemType Directory -Path $out
Write-EvidenceJson (Join-Path $out 'reconciled-matrix.json') $result
$rows | Select-Object key,platform,canonicalName,effectiveName,expectedAvailability,observedDiscovery,reconciliation,execution,precedence,@{n='collision';e={$_.resolution.collision}},@{n='flags';e={$_.flags -join ';'}} | Export-Csv -LiteralPath (Join-Path $out 'reconciled-matrix.csv') -Encoding utf8 -NoTypeInformation
$stats | Export-Csv -LiteralPath (Join-Path $out 'reconciliation-summary.csv') -Encoding utf8 -NoTypeInformation
Write-Host 'PHASE 01C.3h MERGE PASS - 564 cells, 369 static UNKNOWN retained, 41 context review; execution NOT_TESTED.'
Write-Host "Output: $out"
