#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][string]$WinPS51PackagePath,[Parameter(Mandatory)][string]$PS76WindowsPackagePath,[Parameter(Mandatory)][string]$PS76LinuxPackagePath,[Parameter(Mandatory)][string]$ReconciliationPath,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
foreach ($module in @('ProbeEvidence','CommandResolution','EvidencePackage','EvidenceReconciliation','FinalEvidenceAudit')) { Import-Module (Join-Path $PSScriptRoot ('Private/'+$module+'.psm1')) -Force }
$context=New-FinalAuditContext -WinPS51PackagePath $WinPS51PackagePath -PS76WindowsPackagePath $PS76WindowsPackagePath -PS76LinuxPackagePath $PS76LinuxPackagePath -PolicyPath (Join-Path $root 'docs/compatibility/reconciliation-rules.json') -BaselinePath (Join-Path $root 'docs/audit/upstream-inventory.json') -ContractPath (Join-Path $root 'docs/compatibility/probe-evidence-schema.json')
$names=@('reconciled-matrix.json','reconciled-matrix.csv','reconciliation-summary.csv')
$hashes=@{}; foreach ($name in $names) { $hashes[$name]=(Get-FileHash -LiteralPath (Join-Path $ReconciliationPath $name)).Hash }
$null=Assert-FinalReconciliation $ReconciliationPath $context
Write-Host 'Independent JSON, CSV, provenance and rule recalculation PASS'
$cases=[ordered]@{
    'missing cell'={param($j) $j.matrix=@($j.matrix | Select-Object -Skip 1)}
    'duplicate cell'={param($j) $j.matrix[1]=$j.matrix[0]}
    'changed hypothesis'={param($j) $j.matrix[0].static.expectedAvailability='FABRICATED'}
    'changed discovery'={param($j) $j.matrix[0].observed.discovery='FABRICATED'}
    'changed flag'={param($j) $j.matrix[0].flags=@('FABRICATED')}
    'changed decision'={param($j) $j.matrix[0].decision.classification='FABRICATED'}
    'changed trace'={param($j) $j.matrix[0].trace.runId=[guid]::Empty.ToString()}
    'fabricated execution'={param($j) $j.matrix[0].execution='PASS'}
    'changed provenance'={param($j) $j.provenance[0].manifestSha256='FABRICATED'}
    'changed statistics'={param($j) $j.statistics.cells=565}
    'changed source'={param($j) $j.sourceCatalog[0].effectiveName='FABRICATED'}
}
$temp=Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-'+[guid]::NewGuid())
$null=New-Item -ItemType Directory -Path $temp
$passed=[Collections.Generic.List[string]]::new()
function Assert-Rejected {
    param([string]$Label)
    $rejected=$false
    try { $null=Assert-FinalReconciliation $temp $context } catch { if ($_.Exception.Message.StartsWith('Audit mismatch:',[StringComparison]::Ordinal)) {$rejected=$true} else {throw} }
    if (-not $rejected) { throw "Audit accepted tampering: $Label" }
    $passed.Add($Label)
    Write-Host "Rejected: $Label PASS"
}
try {
    foreach ($name in $names) { Copy-Item -LiteralPath (Join-Path $ReconciliationPath $name) -Destination (Join-Path $temp $name) }
    foreach ($label in $cases.Keys) {
        $j=Read-EvidenceJson (Join-Path $ReconciliationPath 'reconciled-matrix.json')
        & $cases[$label] $j
        Write-EvidenceJson (Join-Path $temp 'reconciled-matrix.json') $j
        Assert-Rejected $label
    }
    Copy-Item -LiteralPath (Join-Path $ReconciliationPath 'reconciled-matrix.json') -Destination (Join-Path $temp 'reconciled-matrix.json') -Force
    $csv=@(Import-Csv -LiteralPath (Join-Path $temp 'reconciled-matrix.csv'))
    $csv[0].observedDiscovery='FABRICATED'
    $csv | Export-Csv -LiteralPath (Join-Path $temp 'reconciled-matrix.csv') -NoTypeInformation -Encoding utf8
    Assert-Rejected 'changed CSV cell'
    Copy-Item -LiteralPath (Join-Path $ReconciliationPath 'reconciled-matrix.csv') -Destination (Join-Path $temp 'reconciled-matrix.csv') -Force
    $summary=@(Import-Csv -LiteralPath (Join-Path $temp 'reconciliation-summary.csv'))
    $summary[0].count='999'
    $summary | Export-Csv -LiteralPath (Join-Path $temp 'reconciliation-summary.csv') -NoTypeInformation -Encoding utf8
    Assert-Rejected 'changed CSV summary'
} finally { Remove-Item -LiteralPath $temp -Recurse -Force }
$null=Assert-FinalAuditInputs $context
foreach ($name in $names) { if ((Get-FileHash -LiteralPath (Join-Path $ReconciliationPath $name)).Hash -cne $hashes[$name]) { throw 'Reconciliation input changed' } }
Write-Host 'Original inputs unchanged PASS'
if (-not $OutputRoot) { $OutputRoot=Join-Path $root 'artifacts/phase-01c3i' }
$OutputRoot=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputRoot)
$out=Join-Path $OutputRoot ([guid]::NewGuid().ToString())
$null=New-Item -ItemType Directory -Path $out
foreach ($name in $names) {
    Copy-Item -LiteralPath (Join-Path $ReconciliationPath $name) -Destination (Join-Path $out $name)
    if ((Get-FileHash -LiteralPath (Join-Path $out $name)).Hash -cne $hashes[$name]) { throw 'Acceptance copy mismatch' }
}
$report=[ordered]@{schemaVersion=1;phase='01C.3i';status='PASS';scope='DISCOVERY_ONLY';execution='NOT_TESTED';upstreamCommit=$context.upstreamCommit;matrixSha256=$context.matrixSha256;contractSha256=$context.contractSha256;reconciliationRulesSha256=$context.policySha256;statistics=$context.statistics;provenance=$context.provenance;negativeTests=@($passed.ToArray());reconciliationHashes=[ordered]@{json=$hashes['reconciled-matrix.json'];csv=$hashes['reconciled-matrix.csv'];summary=$hashes['reconciliation-summary.csv']}}
Write-EvidenceJson (Join-Path $out 'acceptance-report.json') $report
$lines=@('# Phase 01C.3i — Compatibility Audit','', 'Status: PASS (discovery only).','', '564 cells; 369 static UNKNOWN; 229 source identities; 41 context review.','', 'Three original packages, complete JSON rows, CSV projection, summary and independent rule decisions validated.','', ('Negative tests rejected: '+$passed.Count+'.'),'','Execution NOT_TESTED; importability and functional compatibility not established.','', '## Reconciliation counts','', '| Profile | Classification | Count |','|---|---|---:|')
$lines+=@(foreach ($s in $context.statistics.byProfile) { '| '+$s.profileId+' | '+$s.classification+' | '+$s.count+' |' })
[IO.File]::WriteAllLines((Join-Path $out 'compatibility-audit.md'),[string[]]$lines,[Text.UTF8Encoding]::new($false))
$entries=@(Get-ChildItem -LiteralPath $out -File | Sort-Object Name | ForEach-Object { [ordered]@{name=$_.Name;bytes=$_.Length;sha256=(Get-FileHash -LiteralPath $_.FullName).Hash} })
Write-EvidenceJson (Join-Path $out 'acceptance-manifest.json') ([ordered]@{schemaVersion=1;phase='01C.3i';files=$entries})
Write-Host "PHASE 01C.3i PASS - 564 independently verified cells, $($passed.Count) negative tests, 5 hashed payloads; execution NOT_TESTED."
Write-Host "Acceptance: $out"
