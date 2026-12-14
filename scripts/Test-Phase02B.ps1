#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-Phase02A.ps1')
$root=Split-Path -Parent $PSScriptRoot
function Read-Json([string]$p) {Get-Content -LiteralPath (Join-Path $root $p) -Raw | ConvertFrom-Json -DateKind String}
$commit='6354a3451dd3577bd2789e98b9ec590f57efd6f1'
$tree='cc6f85ff4dc0a88a53ab75e83594fb488ca51121'
$actual=git -C $root rev-parse ($commit+'^{tree}')
if ($LASTEXITCODE -ne 0 -or $actual -cne $tree) {throw 'Baseline mismatch'}
$source='docs/architecture/course-architecture.json'
$rulesPath='docs/compatibility/replacement-rules.json'
$blobs=@{}
foreach ($p in @($source,$rulesPath)) {
    $b=git -C $root rev-parse ($commit+':'+$p)
    if ($LASTEXITCODE -ne 0) {throw 'Baseline blob unavailable'}
    $w=git -C $root hash-object "--path=$p" -- (Join-Path $root $p)
    if ($LASTEXITCODE -ne 0 -or $w -cne $b) {throw 'Source changed'}
    $blobs[$p]=$b
}
$base=Read-Json $source
$rules=Read-Json $rulesPath
$path='docs/architecture/module-design.json'
function Assert-Design($a) {
    if ($a.schemaVersion -ne 1 -or $a.scope -cne 'MODULE_DESIGN_AND_TRAINING_TRACKS' -or $a.baselineCommit -cne $commit -or $a.baselineTree -cne $tree -or $a.architectureBlob -cne $blobs[$source] -or $a.replacementRulesBlob -cne $blobs[$rulesPath] -or $a.status -cne 'DESIGN_CANDIDATE' -or $a.execution -cne 'NOT_TESTED') {throw 'Invalid header'}
    if ($a.modules.Count -ne 20) {throw 'Invalid module mapping'}
    $seen=@{};$lessonMap=@{};$commandCount=0
    foreach ($m in $a.modules) {
        $o=@($base.modules | Where-Object id -CEQ $m.id)
        if ($o.Count -ne 1 -or $seen.ContainsKey($m.id)) {throw 'Invalid module mapping'}
        $seen[$m.id]=$true
        if ($m.title -cne $o[0].title -or $m.origin -cne $o[0].origin -or ($m.sourcePairs -join '|') -cne ($o[0].sourcePairs -join '|') -or ($m.dependsOn -join '|') -cne ($o[0].dependsOn -join '|') -or $m.parentObjective -cne $o[0].objectives[0].id -or $m.status -cne 'DESIGN_CANDIDATE' -or $m.execution -cne 'NOT_TESTED') {throw 'Invalid module mapping'}
        $total=0
        if ($m.lessons.Count -lt 2) {throw 'Invalid lesson'}
        foreach ($l in $m.lessons) {
            if ($l.id -cnotmatch ('^'+$m.id+'-L[0-9]{2}$') -or $lessonMap.ContainsKey($l.id) -or $l.parentObjective -cne $m.parentObjective -or $l.status -cne 'DESIGN_CANDIDATE' -or $l.execution -cne 'NOT_TESTED' -or [string]::IsNullOrWhiteSpace($l.objective) -or [string]::IsNullOrWhiteSpace($l.evidence)) {throw 'Invalid lesson'}
            $n=0
            foreach ($k in @('theory','demo','practice')) {
                if ($l.minutes.$k -isnot [long] -and $l.minutes.$k -isnot [int]) {throw 'Invalid lesson budget'}
                if ($l.minutes.$k -le 0) {throw 'Invalid lesson budget'}
                $n+=$l.minutes.$k
            }
            if ($n -ne $l.minutes.total) {throw 'Invalid lesson budget'}
            $total+=$n
            $lessonMap[$l.id]=[pscustomobject]@{lesson=$l;track=$m.track;module=$m.id}
            if ($l.commands.Count -lt 1) {throw 'Invalid command'}
            foreach ($c in $l.commands) {
                if ($c.name -cnotmatch '^[A-Za-z][A-Za-z0-9-]*$' -or $c.name -ieq 'Invoke-Expression' -or $c.mode -cnotin @('LOCAL_FIXTURE_CANDIDATE','WINDOWS_LAB_CANDIDATE','DEPENDENCY_CANDIDATE','OFFLINE_REFERENCE','DESIGN_ONLY') -or $c.execution -cne 'NOT_TESTED' -or [string]::IsNullOrWhiteSpace($c.gate)) {throw 'Invalid command'}
                if (($m.id -cin @('M09','M10') -or $c.name -ceq 'Invoke-MgGraphRequest') -and $c.mode -cne 'OFFLINE_REFERENCE') {throw 'Invalid cloud boundary'}
                $commandCount++
            }
        }
        if ($total -ne $m.minutes) {throw 'Invalid lesson budget'}
    }
    if ($lessonMap.Count -ne 43 -or $commandCount -ne 111) {throw 'Invalid lesson'}
    $expected=[ordered]@{STANDARD=@(1,11,5);ADVANCED=@(12,16,3);SECURITY_API=@(17,18,2);DEVOPS=@(19,19,1);SQL=@(20,20,2)}
    if ($a.tracks.Count -ne 5 -or $a.schedule.Count -ne 13) {throw 'Invalid track budget'}
    $seen=@{};$delivered=@{};$minutes=0
    foreach ($t in $a.tracks) {
        if ($t.id -cnotin $expected.Keys -or $seen.ContainsKey($t.id)) {throw 'Invalid track budget'}
        $seen[$t.id]=$true
        $spec=$expected[$t.id]
        $ids=@($spec[0]..$spec[1] | ForEach-Object {'M{0:D2}' -f $_})
        if (($t.modules -join '|') -cne ($ids -join '|') -or $t.days -ne $spec[2] -or $t.minutes -ne (360*$t.days) -or [string]::IsNullOrWhiteSpace($t.profile)) {throw 'Invalid track budget'}
        $mods=@($a.modules | Where-Object track -CEQ $t.id)
        if (($mods.id -join '|') -cne ($ids -join '|') -or ($mods | Measure-Object minutes -Sum).Sum -ne $t.minutes) {throw 'Invalid track budget'}
        $external=@($mods.dependsOn | Where-Object {$_ -cnotin $ids} | Sort-Object -Unique)
        if (($external -join '|') -cne ((@($t.requires | Sort-Object -Unique)) -join '|')) {throw 'Invalid track prerequisites'}
        $days=@($a.schedule | Where-Object track -CEQ $t.id)
        if ($days.Count -ne $t.days -or (($days.day -join '|') -cne ((1..$t.days) -join '|'))) {throw 'Invalid schedule'}
        $expectedOrder=@(foreach ($m in $mods) {foreach ($l in $m.lessons) {foreach ($k in @('theory','demo','practice')) {$l.id+'|'+$k}}})
        $order=[Collections.Generic.List[string]]::new()
        $last=''
        foreach ($day in $days) {
            $n=0
            foreach ($s in $day.segments) {
                if (-not $lessonMap.ContainsKey($s.lesson) -or $lessonMap[$s.lesson].track -cne $t.id -or $s.kind -cnotin @('theory','demo','practice') -or $s.minutes -le 0 -or ($s.minutes -isnot [int] -and $s.minutes -isnot [long])) {throw 'Invalid schedule'}
                $key=$s.lesson+'|'+$s.kind
                if ($key -cne $last) {$order.Add($key);$last=$key}
                if (-not $delivered.ContainsKey($key)) {$delivered[$key]=0}
                $delivered[$key]+=$s.minutes
                $n+=$s.minutes
            }
            if ($n -ne 360 -or $day.minutes -ne $n) {throw 'Invalid schedule'}
            $minutes+=$n
        }
        if (($order -join ';') -cne ($expectedOrder -join ';')) {throw 'Invalid schedule'}
    }
    foreach ($id in $lessonMap.Keys) {
        foreach ($k in @('theory','demo','practice')) {
            if ($delivered[$id+'|'+$k] -ne $lessonMap[$id].lesson.minutes.$k) {throw 'Invalid schedule'}
        }
    }
    if ($minutes -ne 4680) {throw 'Invalid schedule'}
    if ($a.review.REV01.status -cne 'OPEN' -or $a.review.REV03.status -cne 'OPEN' -or $a.review.REV01.rules.Count -ne 34) {throw 'Invalid review'}
    $seen=@{}
    foreach ($q in $a.review.REV01.rules) {
        $key=$q.name+'|'+$q.platform
        $o=@($rules.rules | Where-Object {$_.name -ceq $q.name -and $_.platform -ceq $q.platform})
        if ($o.Count -ne 1 -or $seen.ContainsKey($key) -or $q.strategy -cne $o[0].strategy -or $q.replacement -cne $o[0].replacement -or $q.disposition -cne 'NOT_APPROVED_FOR_RUNNABLE_USE_ON_THIS_PROFILE' -or $q.execution -cne 'NOT_TESTED') {throw 'Invalid review'}
        $seen[$key]=$true
    }
    if (($a.obligations | ConvertTo-Json -Depth 30 -Compress) -cne ($base.obligations | ConvertTo-Json -Depth 30 -Compress)) {throw 'Changed handoff'}
}
$a=Read-Json $path
Assert-Design $a
Write-Host '20 modules, 43 lessons, 111 command occurrences, 13 days, 4680 minutes, 34 exclusions, 7 obligations PASS'
foreach ($case in @('lost module','missing objective','wrong lesson budget','wrong schedule','mandatory live cloud','fabricated command execution','lost exclusion','changed handoff')) {
    $bad=Read-Json $path
    switch ($case) {
        'lost module' {$bad.modules=@($bad.modules | Select-Object -Skip 1)}
        'missing objective' {$bad.modules[0].lessons[0].objective=''}
        'wrong lesson budget' {$bad.modules[0].lessons[0].minutes.total=1}
        'wrong schedule' {$bad.schedule[0].segments[0].minutes++}
        'mandatory live cloud' {$bad.modules[8].lessons[0].commands[0].mode='LOCAL_FIXTURE_CANDIDATE'}
        'fabricated command execution' {$bad.modules[0].lessons[0].commands[0].execution='PASS'}
        'lost exclusion' {$bad.review.REV01.rules=@($bad.review.REV01.rules | Select-Object -Skip 1)}
        'changed handoff' {$bad.obligations[0].status='CLOSED'}
    }
    $rejected=$false
    try {Assert-Design $bad} catch {
        if ($_.Exception.Message -cin @('Invalid module mapping','Invalid lesson','Invalid lesson budget','Invalid schedule','Invalid cloud boundary','Invalid command','Invalid review','Changed handoff')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid design accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
Write-Host 'PHASE 02B PASS - 20 modules, 43 lessons, 5 tracks, 13 days, 4680 minutes, 8 negative cases; design only.'
