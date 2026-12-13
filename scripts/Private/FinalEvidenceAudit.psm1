#Requires -Version 7.6
Set-StrictMode -Version Latest
function Assert-AuditEqual {
    param($Actual,$Expected,[string]$Label)
    $a=ConvertTo-Json -InputObject $Actual -Depth 30 -Compress
    $e=ConvertTo-Json -InputObject $Expected -Depth 30 -Compress
    if ($a -cne $e) { throw "Audit mismatch: $Label" }
}
function Get-AuditDecision {
    param($Static,$Observed,$Resolution,$Policy)
    $rule=@($Policy.rules | Where-Object { $_.expected -ceq $Static.expectedAvailability -and $_.observed -ceq $Observed.discovery })
    if ($rule.Count -ne 1) { throw 'Audit policy coverage mismatch' }
    $label=$rule[0].classification
    $collision=$Observed.discovery -ceq 'AMBIGUOUS' -or $Resolution.collision -cne 'NONE'
    $alias=$Resolution.aliasComparison -cin @('EXPECTED_TARGET_DIFFERS','UNRESOLVED')
    $flags=@(
        if ($Static.expectedAvailability -ceq 'UNKNOWN') {'STATIC_UNKNOWN_RETAINED'}
        if ($Observed.discovery -ceq 'FOUND_AVAILABLE_METADATA') {'IMPORTABILITY_NOT_TESTED'}
        if ($Observed.discovery -ceq 'NOT_FOUND_IN_SCOPE') {'ABSENCE_IS_SCOPE_LIMITED'}
        if ($collision) {'COLLISION_REVIEW'}
        if ($alias) {'ALIAS_REVIEW'}
        if ($Static.expectedAvailability -cin @('MODULE_REQUIRED','COMPATIBILITY_LAYER','EXTERNAL_DEPENDENCY')) {'DEPENDENCY_REVIEW'}
        if ($Static.securityFlags.Count -gt 0) {'SECURITY_REVIEW'}
        if ($Static.effectiveName -ieq 'Set-ExecutionPolicy' -or $Static.expectedAvailability -cin @('WINDOWS_ONLY','UNSUPPORTED')) {'PLATFORM_SEMANTICS_REVIEW'}
    )
    if ($Observed.discovery -cnotin @('ERROR','SKIPPED') -and $collision) { $label='AMBIGUOUS_EVIDENCE' }
    elseif ($label -ceq 'HYPOTHESIS_SUPPORTED' -and $alias) { $label='CONTRADICTION_REVIEW' }
    [pscustomobject]@{classification=$label;ruleKey=($Static.expectedAvailability+'|'+$Observed.discovery);ruleClassification=$rule[0].classification;flags=$flags;execution='NOT_TESTED';precedence='NOT_EVALUATED'}
}
function New-FinalAuditContext {
    param([string]$WinPS51PackagePath,[string]$PS76WindowsPackagePath,[string]$PS76LinuxPackagePath,[string]$PolicyPath,[string]$BaselinePath,[string]$ContractPath)
    $paths=[ordered]@{WINPS51=$WinPS51PackagePath;PS76_WINDOWS=$PS76WindowsPackagePath;PS76_LINUX=$PS76LinuxPackagePath}
    $policy=Read-EvidenceJson $PolicyPath
    $null=New-ReconciliationRuleIndex $policy
    $policyHash=(Get-FileHash -LiteralPath $PolicyPath).Hash
    $contractHash=(Get-FileHash -LiteralPath $ContractPath).Hash
    $baseline=Read-EvidenceJson $BaselinePath
    $matrix=$null; $matrixHash=$null; $provenance=@(); $reports=@{}; $manifestHashes=@{}
    foreach ($profile in $paths.Keys) {
        $path=$paths[$profile]
        $null=Assert-ProfilePackage $path $profile
        $manifestPath=Join-Path $path 'evidence-manifest.json'
        $m=Read-EvidenceJson $manifestPath
        $mh=(Get-FileHash -LiteralPath $manifestPath).Hash
        $manifestHashes[$profile]=$mh
        if ($null -eq $matrix) { $matrix=Read-EvidenceJson (Join-Path $path 'matrix.json'); $matrixHash=$m.matrixSha256 }
        if ($m.matrixSha256 -cne $matrixHash -or $m.upstreamCommit -cne $baseline.upstream.commit -or (Get-FileHash -LiteralPath (Join-Path $path 'contract.json')).Hash -cne $contractHash) { throw 'Audit baseline mismatch' }
        $report=Read-EvidenceJson (Join-Path $path 'evidence.json')
        $ri=@{}; $si=@{}
        foreach ($row in $report.records) { $ri.Add($row.key,$row) }
        foreach ($row in $report.resolution) { $si.Add($row.key,$row) }
        $reports[$profile]=@{records=$ri;resolution=$si;runId=$m.runId}
        $provenance+=@([pscustomobject]@{profileId=$profile;collectorCommit=$m.collectorCommit;manifestSha256=$mh;evidenceSha256=($m.files | Where-Object name -CEQ 'evidence.json').sha256;runId=$m.runId;repeatRunId=$m.repeatRunId;host=$report.host})
    }
    if ($matrix.matrix.Count -ne 564 -or $matrix.sourceCatalog.Count -ne 229 -or $matrix.contextReview.Count -ne 41 -or @($matrix.matrix | Where-Object expectedAvailability -CEQ 'UNKNOWN').Count -ne 369) { throw 'Audit static coverage mismatch' }
    $catalog=@{}; foreach ($entry in $matrix.sourceCatalog) { $catalog.Add($entry.key,$entry) }
    $contextKeys=@{}; foreach ($entry in $matrix.contextReview) {
        $contextKeys.Add($entry.key,$true)
        if (-not $catalog.ContainsKey($entry.key) -or $entry.route -cne 'CONTEXT_REVIEW') { throw 'Audit context identity mismatch' }
        Assert-AuditEqual $entry $catalog[$entry.key] 'context catalog identity'
    }
    $candidateKeys=@($matrix.sourceCatalog | Where-Object route -CEQ 'COMPATIBILITY_CANDIDATE' | ForEach-Object key)
    if ($candidateKeys.Count -ne 188) { throw 'Audit candidate coverage mismatch' }
    $rows=@{}; $counts=@{}
    foreach ($s in $matrix.matrix) {
        $p=$s.platform; $k=$s.key; $id=$p+'|'+$k
        if ($p -cnotin @($paths.Keys) -or $k -cnotin $candidateKeys -or $contextKeys.ContainsKey($k) -or -not $reports[$p].records.ContainsKey($k) -or -not $reports[$p].resolution.ContainsKey($k)) { throw 'Audit source identity mismatch' }
        $o=$reports[$p].records[$k]; $z=$reports[$p].resolution[$k]
        if ($s.effectiveName -cne $o.effectiveName -or $s.effectiveName -cne $z.effectiveName -or $s.canonicalName -cne $z.originalName -or $s.effectiveName -cne $catalog[$k].effectiveName -or $s.discovery -cne 'NOT_TESTED' -or $s.execution -cne 'NOT_TESTED' -or $o.execution -cne 'NOT_TESTED' -or $z.execution -cne 'NOT_TESTED' -or $z.precedence -cne 'NOT_EVALUATED') { throw 'Audit identity or execution mismatch' }
        $d=Get-AuditDecision $s $o $z $policy
        $rows.Add($id,[pscustomobject]@{key=$k;platform=$p;canonicalName=$s.canonicalName;effectiveName=$s.effectiveName;expectedAvailability=$s.expectedAvailability;observedDiscovery=$o.discovery;reconciliation=$d.classification;flags=$d.flags;execution='NOT_TESTED';precedence='NOT_EVALUATED';static=$s;observed=$o;resolution=$z;decision=$d;trace=[ordered]@{sourceKey=$k;manifestSha256=$manifestHashes[$p];runId=$reports[$p].runId}})
        $ck=$p+'|'+$d.classification
        if (-not $counts.ContainsKey($ck)) {$counts[$ck]=0}
        $counts[$ck]++
    }
    foreach ($p in $paths.Keys) { foreach ($k in $candidateKeys) { if (-not $rows.ContainsKey($p+'|'+$k)) { throw 'Audit missing profile cell' } } }
    $stats=@(foreach ($p in $paths.Keys) {
        foreach ($key in @($counts.Keys | Where-Object { $_.StartsWith($p+'|',[StringComparison]::Ordinal) } | Sort-Object)) {
            [pscustomobject]@{profileId=$p;classification=$key.Split('|')[1];count=$counts[$key]}
        }
    })
    [pscustomobject]@{rows=$rows;statistics=[ordered]@{cells=564;staticUnknownCells=369;contextReview=41;sourceIdentities=229;execution='NOT_TESTED';byProfile=$stats};matrixSha256=$matrixHash;contractSha256=$contractHash;upstreamCommit=$baseline.upstream.commit;policySha256=$policyHash;provenance=$provenance;sourceCatalog=$matrix.sourceCatalog;contextReview=$matrix.contextReview;paths=$paths;manifestHashes=$manifestHashes;policyPath=$PolicyPath;baselinePath=$BaselinePath;contractPath=$ContractPath}
}
function Assert-FinalReconciliation {
    param([string]$Directory,$Context)
    $report=Read-EvidenceJson (Join-Path $Directory 'reconciled-matrix.json')
    if ($report.schemaVersion -ne 1 -or $report.mode -cne 'DISCOVERY_RECONCILIATION' -or $report.upstreamCommit -cne $Context.upstreamCommit -or $report.matrixSha256 -cne $Context.matrixSha256 -or $report.contractSha256 -cne $Context.contractSha256 -or $report.reconciliationRulesSha256 -cne $Context.policySha256) { throw 'Audit mismatch: header' }
    Assert-AuditEqual $report.provenance $Context.provenance 'provenance'
    Assert-AuditEqual $report.sourceCatalog $Context.sourceCatalog 'source catalog'
    Assert-AuditEqual $report.contextReview $Context.contextReview 'context review'
    Assert-AuditEqual $report.statistics $Context.statistics 'statistics'
    if ($report.matrix.Count -ne $Context.rows.Count) { throw 'Audit mismatch: JSON coverage' }
    $seen=@{}
    foreach ($row in $report.matrix) {
        $id=$row.platform+'|'+$row.key
        if ($seen.ContainsKey($id) -or -not $Context.rows.ContainsKey($id)) { throw 'Audit mismatch: JSON identity' }
        $seen.Add($id,$true)
        Assert-AuditEqual $row $Context.rows[$id] "JSON row $id"
    }
    $csv=@(Import-Csv -LiteralPath (Join-Path $Directory 'reconciled-matrix.csv'))
    if ($csv.Count -ne $Context.rows.Count) { throw 'Audit mismatch: CSV coverage' }
    $seen=@{}
    foreach ($row in $csv) {
        $id=$row.platform+'|'+$row.key
        if ($seen.ContainsKey($id) -or -not $Context.rows.ContainsKey($id)) { throw 'Audit mismatch: CSV identity' }
        $seen.Add($id,$true)
        $e=$Context.rows[$id]
        $expected=[pscustomobject]@{key=$e.key;platform=$e.platform;canonicalName=$e.canonicalName;effectiveName=$e.effectiveName;expectedAvailability=$e.expectedAvailability;observedDiscovery=$e.observedDiscovery;reconciliation=$e.reconciliation;execution=$e.execution;precedence=$e.precedence;collision=$e.resolution.collision;flags=($e.flags -join ';')}
        Assert-AuditEqual $row $expected "CSV row $id"
    }
    $summary=@(Import-Csv -LiteralPath (Join-Path $Directory 'reconciliation-summary.csv'))
    $expectedSummary=@(foreach ($s in $Context.statistics.byProfile) { [pscustomobject]@{profileId=$s.profileId;classification=$s.classification;count=[string]$s.count} })
    Assert-AuditEqual $summary $expectedSummary 'CSV summary'
    return $true
}
function Assert-FinalAuditInputs {
    param($Context)
    foreach ($p in $Context.paths.Keys) {
        $null=Assert-ProfilePackage $Context.paths[$p] $p
        if ((Get-FileHash -LiteralPath (Join-Path $Context.paths[$p] 'evidence-manifest.json')).Hash -cne $Context.manifestHashes[$p]) { throw 'Audit input changed' }
    }
    if ((Get-FileHash -LiteralPath $Context.policyPath).Hash -cne $Context.policySha256 -or (Get-FileHash -LiteralPath $Context.contractPath).Hash -cne $Context.contractSha256) { throw 'Audit policy or contract changed' }
    return $true
}
Export-ModuleMember -Function New-FinalAuditContext,Assert-FinalReconciliation,Assert-FinalAuditInputs
