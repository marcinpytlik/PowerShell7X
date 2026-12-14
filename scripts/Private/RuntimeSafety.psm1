#Requires -Version 5.1
Set-StrictMode -Version Latest
function New-RuntimeSafetyIndex {
    param([Parameter(Mandatory)]$Policy)
    if ($Policy.schemaVersion -ne 1 -or $Policy.mode -cne 'STATIC_SAFETY_CLASSIFICATION' -or $Policy.executionPolicy -cne 'DENY_ALL') { throw 'Invalid safety policy' }
    $ids=@('S0','S1','S2','S3','S4','S5','S6','S7','SX')
    $categories=@{}
    foreach ($c in $Policy.categories) {
        if ($c.id -cnotin $ids -or $categories.ContainsKey($c.id)) { throw 'Invalid safety category' }
        foreach ($field in @('category','sideEffects','dependency','privilege')) {
            if ([string]::IsNullOrWhiteSpace($c.$field)) { throw 'Missing safety category metadata' }
        }
        $categories.Add($c.id,$c)
    }
    if ($categories.Count -ne 9) { throw 'Safety category coverage mismatch' }
    $rules=@{}
    foreach ($r in $Policy.rules) {
        if ($r.name -notmatch '^[A-Za-z][A-Za-z0-9]*-[A-Za-z][A-Za-z0-9]*$' -or $r.category -cnotin $ids -or $rules.ContainsKey($r.name)) { throw 'Invalid or duplicate safety rule' }
        $rules.Add($r.name,$r.category)
    }
    [pscustomobject]@{categories=$categories;rules=$rules}
}
function Get-RuntimeSafetyClassification {
    param([Parameter(Mandatory)]$Candidate,[Parameter(Mandatory)]$Index)
    if ($Candidate.route -cne 'COMPATIBILITY_CANDIDATE' -or $Candidate.runtime -cne 'NOT_TESTED') { throw 'Invalid safety candidate' }
    $id='SX'; $basis='DEFAULT_UNCLASSIFIED'
    if ($Candidate.classification -cin @('SCRIPT','EXTERNAL_APPLICATION','FUNCTION_CANDIDATE')) { $basis='NON_CMDLET_REVIEW' }
    elseif ($Index.rules.ContainsKey($Candidate.effectiveName)) { $id=$Index.rules[$Candidate.effectiveName]; $basis='EXACT_NAME_RULE' }
    # Preserve flags and escalate known hazards; never infer safety from a verb or discovery result.
    $flags=@($Candidate.securityFlags)
    if ($flags -ccontains 'DESTRUCTIVE_OPERATION_REVIEW') { $id='S7'; $basis='SECURITY_FLAG_OVERRIDE' }
    elseif ($flags -ccontains 'REMOTE_EXECUTION_REVIEW') { $id='S6'; $basis='SECURITY_FLAG_OVERRIDE' }
    elseif (@($flags | Where-Object { $_ -cin @('DYNAMIC_CODE_REVIEW','EXECUTION_POLICY_REVIEW','REMOTING_CONFIGURATION_REVIEW','PERMISSION_SCOPE_REVIEW') }).Count -gt 0) { $id='S4'; $basis='SECURITY_FLAG_OVERRIDE' }
    elseif ($flags -ccontains 'EXTERNAL_REQUEST_REVIEW') { $id='S5'; $basis='SECURITY_FLAG_OVERRIDE' }
    elseif ($flags.Count -gt 0) { $id='SX'; $basis='UNREVIEWED_SECURITY_FLAG' }
    $c=$Index.categories[$id]
    [pscustomobject]@{key=$Candidate.key;canonicalName=$Candidate.canonicalName;effectiveName=$Candidate.effectiveName;sourceClassification=$Candidate.classification;riskClass=$id;riskCategory=$c.category;sideEffects=$c.sideEffects;dependency=$c.dependency;privilege=$c.privilege;basis=$basis;securityFlags=$flags;moduleHints=@($Candidate.moduleHints);sourceModules=@($Candidate.sourceModules);approval='DENIED';execution='NOT_TESTED';scenarioReviewRequired=$true}
}
Export-ModuleMember -Function New-RuntimeSafetyIndex,Get-RuntimeSafetyClassification
