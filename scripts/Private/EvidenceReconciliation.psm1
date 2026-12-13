#Requires -Version 7.6
Set-StrictMode -Version Latest
function New-ReconciliationRuleIndex {
    param([Parameter(Mandatory)]$Policy)
    $expected=@('NATIVE','MODULE_REQUIRED','WINDOWS_ONLY','COMPATIBILITY_LAYER','EXTERNAL_DEPENDENCY','LAB_SCRIPT','REMOVED','UNSUPPORTED','UNKNOWN')
    $observed=@('FOUND_LOADED','FOUND_AVAILABLE_METADATA','NOT_FOUND_IN_SCOPE','AMBIGUOUS','SKIPPED','ERROR')
    $labels=@('HYPOTHESIS_SUPPORTED','METADATA_ONLY_REVIEW','ABSENCE_REVIEW','DEPENDENCY_REVIEW','PLATFORM_SEMANTICS_REVIEW','CONTRADICTION_REVIEW','UNKNOWN_WITH_EVIDENCE','AMBIGUOUS_EVIDENCE','INSUFFICIENT_EVIDENCE')
    if ($Policy.schemaVersion -ne 1 -or $Policy.scope -cne 'DISCOVERY_ONLY' -or ($Policy.expectedStatuses -join '|') -cne ($expected -join '|') -or ($Policy.observedStatuses -join '|') -cne ($observed -join '|') -or $Policy.rules.Count -ne 54) { throw 'Invalid reconciliation policy' }
    $index=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::Ordinal)
    foreach ($rule in $Policy.rules) {
        if ($rule.expected -cnotin $expected -or $rule.observed -cnotin $observed -or $rule.classification -cnotin $labels) { throw 'Invalid reconciliation rule' }
        $index.Add($rule.expected+'|'+$rule.observed,$rule.classification)
    }
    return ,$index
}
function Get-ReconciliationDecision {
    param([Parameter(Mandatory)]$StaticRow,[Parameter(Mandatory)]$Observed,[Parameter(Mandatory)]$Resolution,[Parameter(Mandatory)]$RuleIndex)
    $key=$StaticRow.expectedAvailability+'|'+$Observed.discovery
    if (-not $RuleIndex.ContainsKey($key)) { throw "Missing reconciliation rule: $key" }
    if ($StaticRow.key -cne $Observed.key -or $StaticRow.key -cne $Resolution.key -or $StaticRow.effectiveName -cne $Observed.effectiveName -or $StaticRow.effectiveName -cne $Resolution.effectiveName -or $StaticRow.canonicalName -cne $Resolution.originalName -or $Observed.execution -cne 'NOT_TESTED' -or $Resolution.execution -cne 'NOT_TESTED' -or $Resolution.precedence -cne 'NOT_EVALUATED') { throw 'Reconciliation identity or execution mismatch' }
    $flags=[Collections.Generic.List[string]]::new()
    if ($StaticRow.expectedAvailability -ceq 'UNKNOWN') { $flags.Add('STATIC_UNKNOWN_RETAINED') }
    if ($Observed.discovery -ceq 'FOUND_AVAILABLE_METADATA') { $flags.Add('IMPORTABILITY_NOT_TESTED') }
    if ($Observed.discovery -ceq 'NOT_FOUND_IN_SCOPE') { $flags.Add('ABSENCE_IS_SCOPE_LIMITED') }
    if ($Observed.discovery -ceq 'AMBIGUOUS' -or $Resolution.collision -cne 'NONE') { $flags.Add('COLLISION_REVIEW') }
    if ($Resolution.aliasComparison -cin @('EXPECTED_TARGET_DIFFERS','UNRESOLVED')) { $flags.Add('ALIAS_REVIEW') }
    if ($StaticRow.expectedAvailability -cin @('MODULE_REQUIRED','COMPATIBILITY_LAYER','EXTERNAL_DEPENDENCY')) { $flags.Add('DEPENDENCY_REVIEW') }
    if ($StaticRow.securityFlags.Count -gt 0) { $flags.Add('SECURITY_REVIEW') }
    if ($StaticRow.effectiveName -ieq 'Set-ExecutionPolicy' -or $StaticRow.expectedAvailability -cin @('WINDOWS_ONLY','UNSUPPORTED')) { $flags.Add('PLATFORM_SEMANTICS_REVIEW') }
    $classification=$RuleIndex[$key]
    # A primary collision or alias discrepancy cannot silently become an unqualified supported hypothesis.
    if ($Observed.discovery -cne 'ERROR' -and $Observed.discovery -cne 'SKIPPED' -and ($Resolution.collision -cne 'NONE' -or $Observed.discovery -ceq 'AMBIGUOUS')) { $classification='AMBIGUOUS_EVIDENCE' }
    elseif ($classification -ceq 'HYPOTHESIS_SUPPORTED' -and $Resolution.aliasComparison -cin @('EXPECTED_TARGET_DIFFERS','UNRESOLVED')) { $classification='CONTRADICTION_REVIEW' }
    [pscustomobject]@{classification=$classification;ruleKey=$key;ruleClassification=$RuleIndex[$key];flags=@($flags.ToArray());execution='NOT_TESTED';precedence='NOT_EVALUATED'}
}
Export-ModuleMember -Function New-ReconciliationRuleIndex,Get-ReconciliationDecision
