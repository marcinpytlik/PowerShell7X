#Requires -Version 5.1
Set-StrictMode -Version Latest
function Assert-RuntimeFields {
    param($Object,[string[]]$Fields)
    if ($null -eq $Object) { throw 'Missing runtime object' }
    foreach ($field in $Fields) {
        if ($null -eq $Object.PSObject.Properties[$field]) { throw "Missing runtime field: $field" }
    }
}
function Assert-RuntimeEvidence {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]$Report,
        [Parameter(Mandatory)]$Contract,
        [Parameter(Mandatory)]$Matrix,
        [Parameter(Mandatory)][string]$MatrixSha256,
        [Parameter(Mandatory)][string]$AcceptanceManifestSha256,
        [Parameter(Mandatory)][string]$ScenarioRegistrySha256,
        [Parameter(Mandatory)]$ScenarioRegistry,
        [switch]$AllowSynthetic
    )
    if ($Contract.schemaVersion -ne 1 -or $Contract.mode -cne 'RUNTIME_SCENARIO_EVIDENCE') { throw 'Invalid runtime contract' }
    Assert-RuntimeFields $Report $Contract.requiredReportFields
    if ($Report.schemaVersion -ne 1 -or $Report.mode -cne $Contract.mode -or $Report.profileId -cnotin $Contract.profiles -or $Report.evidenceKind -cnotin $Contract.evidenceKinds) { throw 'Invalid runtime report header' }
    if ($Report.evidenceKind -ceq 'SYNTHETIC' -and -not $AllowSynthetic) { throw 'Synthetic runtime evidence rejected' }
    # Phase 4a is a contract-only gate. No observed runtime evidence is accepted yet.
    if ($Report.evidenceKind -ceq 'OBSERVED') { throw 'Observed runtime evidence disabled in Phase 01C.4a' }
    $guid=[guid]::Empty
    if (-not [guid]::TryParse([string]$Report.runId,[ref]$guid) -or $guid -eq [guid]::Empty) { throw 'Invalid runtime run identity' }
    foreach ($hash in @($MatrixSha256,$AcceptanceManifestSha256,$ScenarioRegistrySha256)) {
        if ($hash -cnotmatch '^[A-F0-9]{64}$') { throw 'Invalid runtime baseline hash' }
    }
    if ($Report.upstreamCommit -cne $Matrix.upstreamCommit -or $Report.matrixSha256 -cne $MatrixSha256 -or $Report.acceptanceManifestSha256 -cne $AcceptanceManifestSha256 -or $Report.scenarioRegistrySha256 -cne $ScenarioRegistrySha256) { throw 'Runtime baseline mismatch' }
    if ($ScenarioRegistry.schemaVersion -ne 1 -or $ScenarioRegistry.mode -cne 'SYNTHETIC_ONLY') { throw 'Runtime registry not enabled' }
    $matrixKeys=@{}
    foreach ($row in @($Matrix.matrix | Where-Object platform -CEQ $Report.profileId)) { $matrixKeys.Add($row.key,$true) }
    if ($matrixKeys.Count -ne 188) { throw 'Invalid runtime matrix coverage' }
    $registry=@{}
    foreach ($scenario in $ScenarioRegistry.scenarios) {
        if ([string]::IsNullOrWhiteSpace($scenario.id) -or $scenario.stage -cnotin $Contract.stages -or $scenario.profileId -cnotin $Contract.profiles -or $scenario.approval -cne 'SYNTHETIC_ONLY') { throw 'Invalid runtime scenario' }
        $registry.Add($scenario.id,$scenario)
    }
    $expected=@($ScenarioRegistry.scenarios | Where-Object profileId -CEQ $Report.profileId)
    if ($expected.Count -eq 0 -or $Report.records.Count -ne $expected.Count) { throw 'Runtime scenario coverage mismatch' }
    $seen=@{}
    foreach ($record in $Report.records) {
        Assert-RuntimeFields $record $Contract.requiredRecordFields
        if (-not $registry.ContainsKey($record.scenarioId) -or $seen.ContainsKey($record.scenarioId)) { throw 'Unknown or duplicate runtime scenario' }
        $seen.Add($record.scenarioId,$true)
        $scenario=$registry[$record.scenarioId]
        if ($scenario.profileId -cne $Report.profileId -or $scenario.key -cne $record.key -or $scenario.stage -cne $record.stage -or -not $matrixKeys.ContainsKey($record.key)) { throw 'Runtime scenario identity mismatch' }
        if ($record.status -cnotin $Contract.statuses -or [string]::IsNullOrWhiteSpace($record.reason)) { throw 'Invalid runtime outcome' }
        if ($null -eq $record.durationMs -or $record.durationMs -isnot [ValueType] -or $record.durationMs -is [bool] -or $record.durationMs -lt 0 -or $record.durationMs -gt 300000) { throw 'Invalid runtime duration' }
        $assertionIds=@{}
        foreach ($assertion in $record.assertions) {
            Assert-RuntimeFields $assertion $Contract.requiredAssertionFields
            if ([string]::IsNullOrWhiteSpace($assertion.id) -or $assertion.status -cnotin $Contract.assertionStatuses -or $assertionIds.ContainsKey($assertion.id)) { throw 'Invalid runtime assertion' }
            $assertionIds.Add($assertion.id,$true)
        }
        if ($record.status -ceq 'PASS' -and ($record.assertions.Count -eq 0 -or @($record.assertions | Where-Object status -CNE 'PASS').Count -ne 0)) { throw 'Runtime PASS without successful assertions' }
        if ($record.status -ceq 'FAIL' -and @($record.assertions | Where-Object status -CEQ 'FAIL').Count -eq 0) { throw 'Runtime FAIL without failed assertion' }
        if ($record.status -cin @('NOT_TESTED','BLOCKED','SKIPPED') -and ($record.durationMs -ne 0 -or $record.assertions.Count -ne 0)) { throw 'Non-executed runtime outcome contains execution data' }
    }
    return $true
}
Export-ModuleMember -Function Assert-RuntimeEvidence
