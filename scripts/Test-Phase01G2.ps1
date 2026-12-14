#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-Phase01G1.ps1')
$root=Split-Path -Parent $PSScriptRoot
function Read-Json([string]$relative) {Get-Content -LiteralPath (Join-Path $root $relative) -Raw | ConvertFrom-Json -DateKind String}
$base=Read-Json 'docs/modernization/consolidated-backlog.json'
$path='docs/modernization/delivery-roadmap.json'
$owners=@{};$original=@{};$links=@{}
foreach ($p in $base.packages) {
    $original[$p.id]=$p
    foreach ($s in $p.sourceRefs) {$owners[($s.source+':'+$s.id)]=$p.id}
}
function Add-Link([string]$from,[string]$to,[string]$kind) {
    $key=$from+'>'+ $to+'>'+ $kind
    $links.Add($key,($owners[$from]+'>'+ $owners[$to]))
}
foreach ($e in $base.sourceEntries) {
    $from=$e.source+':'+$e.id
    if ($e.source -ceq 'LAB') {
        foreach ($v in $e.record.dependsOn) {Add-Link $from ('LAB:'+$v) 'PREREQUISITE'}
        foreach ($v in $e.record.securityTasks) {Add-Link $from ('SEC:'+$v) 'TRACE_REFERENCE'}
        foreach ($v in $e.record.cloudTasks) {Add-Link $from ('CLOUD:'+$v) 'TRACE_REFERENCE'}
    } elseif ($e.source -ceq 'CLOUD') {Add-Link $from ('SEC:'+$e.record.securityTask) 'TRACE_REFERENCE'}
}
$expectedDelivery=@{MWP01='CORE_REQUIRED';MWP02='CORE_REQUIRED';MWP03='WINDOWS_CONDITIONAL';MWP04='WINDOWS_CONDITIONAL';MWP05='WINDOWS_CONDITIONAL';MWP06='WINDOWS_CONDITIONAL';MWP07='PROFILE_CONDITIONAL';MWP08='WINDOWS_CONDITIONAL';MWP09='WINDOWS_CONDITIONAL';MWP10='AZURE_OPTIONAL';MWP11='M365_OPTIONAL';MWP12='M365_OPTIONAL';MWP13='SQL_OPTIONAL';MWP14='CROSS_CUTTING_REQUIRED'}
function Assert-Roadmap($d) {
    if ($d.schemaVersion -ne 1 -or $d.scope -cne 'MODERNIZATION_DELIVERY_PLAN' -or $d.baselineCommit -cne 'e63cc0114f9b7fe39318366bbff7e711764a5576' -or $d.consolidatedBlobSha -cne 'cd9178d43c43e47eced30f2255c271ff19140f68' -or $d.packages.Count -ne 14) {throw 'Invalid header'}
    $map=@{}
    foreach ($p in $d.packages) {
        if (-not $original.ContainsKey($p.id) -or $map.ContainsKey($p.id)) {throw 'Invalid package'}
        $map[$p.id]=$p
        if ($p.delivery -cne $expectedDelivery[$p.id] -or $p.priority -cne $original[$p.id].priority) {throw 'Invalid delivery policy'}
        if ($p.status -cne 'PLANNED' -or $p.execution -cne 'NOT_TESTED') {throw 'Invalid execution'}
        if ($p.wave -notin (1..5) -or [string]::IsNullOrWhiteSpace($p.entry) -or [string]::IsNullOrWhiteSpace($p.exit)) {throw 'Invalid gate'}
        if ($p.targetPhases.Count -eq 0 -or @($p.targetPhases | Sort-Object -Unique).Count -ne $p.targetPhases.Count -or @($p.targetPhases | Where-Object {$_ -cnotmatch '^(0[2-9]|1[0-2])$'}).Count -gt 0) {throw 'Invalid phase'}
        $historical=@(foreach ($e in $base.sourceEntries) {
            if ($owners[($e.source+':'+$e.id)] -ceq $p.id) {
                if ($e.record.PSObject.Properties['targetPhases']) {$e.record.targetPhases}
                elseif ($e.record.PSObject.Properties['targetPhase']) {$e.record.targetPhase}
            }
        })
        $historical=@($historical | Sort-Object -Unique)
        if (($historical -join '|') -cne ($p.sourceTargetPhases -join '|') -or @($historical | Where-Object {$_ -cne '01E' -and $_ -cnotin $p.targetPhases}).Count -gt 0) {throw 'Invalid phase'}
    }
    if (@($d.packages.wave | Sort-Object -Unique).Count -ne 5) {throw 'Invalid gate'}
    foreach ($p in $d.packages) {
        if (@($p.dependsOn | Sort-Object -Unique).Count -ne $p.dependsOn.Count) {throw 'Invalid prerequisite'}
        foreach ($v in $p.dependsOn) {
            if (-not $map.ContainsKey($v) -or $v -ceq $p.id -or $map[$v].wave -gt $p.wave) {throw 'Invalid prerequisite'}
        }
        if ($p.delivery -in @('CORE_REQUIRED','WINDOWS_CONDITIONAL','CROSS_CUTTING_REQUIRED','SQL_OPTIONAL') -and @($p.dependsOn | Where-Object {$map[$_].delivery -in @('AZURE_OPTIONAL','M365_OPTIONAL')}).Count -gt 0) {throw 'Invalid delivery policy'}
        if ($p.delivery -ceq 'AZURE_OPTIONAL' -and @($p.dependsOn | Where-Object {$map[$_].delivery -ceq 'M365_OPTIONAL'}).Count -gt 0) {throw 'Invalid delivery policy'}
        if ($p.delivery -ceq 'M365_OPTIONAL' -and @($p.dependsOn | Where-Object {$map[$_].delivery -ceq 'AZURE_OPTIONAL'}).Count -gt 0) {throw 'Invalid delivery policy'}
    }
    $done=@{}
    while ($done.Count -lt $map.Count) {
        $before=$done.Count
        foreach ($p in $d.packages) {
            if (-not $done.ContainsKey($p.id) -and @($p.dependsOn | Where-Object {-not $done.ContainsKey($_)}).Count -eq 0) {$done[$p.id]=$true}
        }
        if ($before -eq $done.Count) {throw 'Cyclic prerequisite'}
    }
    $seen=@{}
    foreach ($l in $d.sourceLinks) {
        $key=$l.from+'>'+$l.to+'>'+$l.kind
        if (-not $links.ContainsKey($key) -or $seen.ContainsKey($key) -or $links[$key] -cne ($l.fromPackage+'>'+$l.toPackage)) {throw 'Invalid source link'}
        $seen[$key]=$true
        if ($l.kind -ceq 'PREREQUISITE' -and $l.fromPackage -cne $l.toPackage -and $l.toPackage -cnotin $map[$l.fromPackage].dependsOn) {throw 'Missing source prerequisite'}
    }
    if ($seen.Count -ne $links.Count) {throw 'Invalid source link'}
    $conditions=@($d.conditionalDependencies | ForEach-Object {$_.from+'>'+$_.to+'>'+$_.condition} | Sort-Object)
    $expectedConditions=@('MWP07>MWP03>WINDOWS_SLICE_ONLY','MWP13>MWP07>LINUX_LBK12_SLICE_ONLY','MWP09>MWP03>WINDOWS_SLICE_ONLY','MWP09>MWP07>SELECTED_PLATFORM_SLICE_ONLY','MWP09>MWP08>WINDOWS_SLICE_ONLY' | Sort-Object)
    if (($conditions -join '|') -cne ($expectedConditions -join '|')) {throw 'Invalid conditional scope'}
    foreach ($c in $d.conditionalDependencies) {if ($c.to -cnotin $map[$c.from].dependsOn) {throw 'Invalid conditional scope'}}
    if ($d.preflightGate.package -cne 'MWP14' -or $d.preflightGate.timing -cne 'BEFORE_MUTATION_AND_AFTER_SELECTED_WORK' -or $d.preflightGate.cloudTracks -cne 'INDEPENDENT_APPROVAL' -or $d.preflightGate.policy -cne 'DENY_IF_NOT_READY; OFFLINE_PARTIAL_ONLY') {throw 'Invalid gate'}
    $review=@($d.reviewObligations | ForEach-Object {$_.id+'|'+$_.count+'|'+$_.kind+'|'+$_.targetPhase+'|'+$_.status+'|'+$_.execution})
    if (($review -join ';') -cne 'REV01|369|HISTORICAL_UNKNOWN_CELLS|01H|REVIEW_REQUIRED|NOT_TESTED;REV02|44|HISTORICAL_DEPENDENCY_CELLS|01H|REVIEW_REQUIRED|NOT_TESTED;REV03|41|HISTORICAL_CONTEXT_REVIEW|01H|REVIEW_REQUIRED|NOT_TESTED') {throw 'Invalid review obligations'}
}
$d=Read-Json $path
Assert-Roadmap $d
Write-Host "14 packages, 5 waves, $($links.Count) source links; acyclic planning graph PASS"
foreach ($case in @('duplicate package','cycle','missing source prerequisite','missing source link','mandatory cloud','fabricated execution','late preflight','lost review')) {
    $bad=Read-Json $path
    switch ($case) {
        'duplicate package' {$bad.packages[1].id='MWP01'}
        'cycle' {$bad.packages[0].dependsOn=@('MWP02')}
        'missing source prerequisite' {$bad.packages[3].dependsOn=@('MWP02')}
        'missing source link' {$bad.sourceLinks=@($bad.sourceLinks | Select-Object -Skip 1)}
        'mandatory cloud' {$bad.packages[9].delivery='CORE_REQUIRED'}
        'fabricated execution' {$bad.packages[0].execution='PASS'}
        'late preflight' {$bad.preflightGate.timing='AFTER_ONLY'}
        'lost review' {$bad.reviewObligations[0].count=0}
    }
    $rejected=$false
    try {Assert-Roadmap $bad} catch {
        if ($_.Exception.Message -cin @('Invalid package','Cyclic prerequisite','Missing source prerequisite','Invalid source link','Invalid delivery policy','Invalid execution','Invalid gate','Invalid review obligations')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid roadmap accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
Write-Host 'PHASE 01G.2 PASS - 14 packages, 5 waves, source links preserved, 3 review obligations, 8 negative cases; execution NOT_TESTED.'
