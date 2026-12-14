#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
function Read-Json([string]$relative) {Get-Content -LiteralPath (Join-Path $root $relative) -Raw | ConvertFrom-Json -DateKind String}
$commit='15e2500950d6e840e8b7bc496e9f71a724ae16ac'
$tree='6d427851acf2dc478c2dde4a321c93467cef981c'
$actualTree=git -C $root rev-parse ($commit+'^{tree}')
if ($LASTEXITCODE -ne 0 -or $actualTree -cne $tree) {throw 'Baseline tree mismatch'}
$paths=@(
    'docs/audit/training-architecture-handoff.json'
    'docs/audit/lab-content-audit.json'
    'docs/audit/upstream-inventory.json'
    'docs/laboratory/lab-profiles.json'
    'docs/modernization/consolidated-backlog.json'
    'docs/modernization/delivery-roadmap.json'
    'docs/acceptance/PHASE-01.md'
    'docs/decisions/ADR-0001-baseline.md'
)
$blobs=@{}
foreach ($relative in $paths) {
    $blob=git -C $root rev-parse ($commit+':'+$relative)
    if ($LASTEXITCODE -ne 0 -or $blob -cnotmatch '^[0-9a-f]{40}$') {throw 'Source blob unavailable'}
    $working=git -C $root hash-object "--path=$relative" -- (Join-Path $root $relative)
    if ($LASTEXITCODE -ne 0 -or $working -cne $blob) {throw "Source changed: $relative"}
    $blobs[$relative]=$blob
}
$handoff=Read-Json 'docs/audit/training-architecture-handoff.json'
$audit=Read-Json 'docs/audit/lab-content-audit.json'
$profiles=Read-Json 'docs/laboratory/lab-profiles.json'
$path='docs/architecture/course-architecture.json'
function Assert-Architecture($a) {
    if ($a.schemaVersion -ne 1 -or $a.scope -cne 'COURSE_ARCHITECTURE_DESIGN' -or $a.baselineCommit -cne $commit -or $a.baselineTree -cne $tree -or $a.status -cne 'DESIGN_CANDIDATE' -or $a.execution -cne 'NOT_TESTED') {throw 'Invalid header'}
    if ($a.sources.Count -ne $paths.Count) {throw 'Invalid source set'}
    $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($s in $a.sources) {
        if ($s.path -cnotin $paths -or -not $seen.Add($s.path) -or $s.blobSha -cne $blobs[$s.path]) {throw 'Invalid source set'}
    }
    if ($a.modules.Count -ne 20) {throw 'Invalid module set'}
    $ids=@(1..20 | ForEach-Object {'M{0:D2}' -f $_})
    $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $pairs=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $lo=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($m in $a.modules) {
        if ($m.id -cnotin $ids -or -not $seen.Add($m.id) -or $m.status -cne 'DESIGN_CANDIDATE' -or $m.execution -cne 'NOT_TESTED') {throw 'Invalid module set'}
        if ($m.id -cle 'M11') {
            if ($m.origin -cne 'AZ040_MODERNIZED' -or $m.sourceModule -cne $m.id -or $m.sourcePairs.Count -lt 1) {throw 'Invalid origin'}
            foreach ($p in $m.sourcePairs) {
                if ($p -cnotin $audit.pairs.id -or -not $pairs.Add($p) -or ('M'+($p.Substring(0,2))) -cne $m.id) {throw 'Invalid source pair'}
            }
        } elseif ($m.origin -cne 'AUTHOR_EXTENSION' -or $null -ne $m.sourceModule -or $m.sourcePairs.Count -ne 0) {throw 'Invalid origin'}
        foreach ($d in $m.dependsOn) {if ($d -cnotin $ids -or $d -cge $m.id) {throw 'Invalid dependency'}}
        if ($m.objectives.Count -ne 1 -or $m.objectives[0].id -cne ($m.id+'-LO01') -or -not $lo.Add($m.objectives[0].id) -or [string]::IsNullOrWhiteSpace($m.objectives[0].statement) -or [string]::IsNullOrWhiteSpace($m.objectives[0].evidence)) {throw 'Invalid objective'}
    }
    if ($pairs.Count -ne 12 -or $pairs.Count -ne $audit.pairs.Count) {throw 'Invalid source pair'}
    if (($a.obligations | ConvertTo-Json -Depth 30 -Compress) -cne ($handoff.deliveryItems | ConvertTo-Json -Depth 30 -Compress) -or ($a.architectureGates -join '|') -cne ($handoff.architectureGates -join '|') -or ($a.backlog | ConvertTo-Json -Compress) -cne ($handoff.backlog | ConvertTo-Json -Compress) -or $a.reviewPlan.status -cne 'OPEN') {throw 'Changed handoff'}
    if (($a.profiles -join '|') -cne ($profiles.profiles.id -join '|') -or $a.delivery.standardDays -ne 5 -or $a.delivery.netMinutesPerDay -ne 360 -or $a.delivery.standardMinutes -ne 1800 -or $a.delivery.status -cne 'DESIGN_CANDIDATE') {throw 'Invalid delivery model'}
    if ($a.technology.primary -cne 'PowerShell 7.6.x' -or $a.technology.legacy -cne 'Windows PowerShell 5.1' -or $a.technology.versionPins -cne 'DEFERRED_PHASE_05') {throw 'Invalid technology'}
}
$a=Read-Json $path
Assert-Architecture $a
Write-Host '20 modules, 12 source pairs, 20 objectives, 7 open obligations, 8 pinned sources PASS'
foreach ($case in @('duplicate module','lost source pair','fabricated runtime','invalid dependency','missing objective evidence','changed handoff')) {
    $bad=Read-Json $path
    switch ($case) {
        'duplicate module' {$bad.modules[1]=$bad.modules[0]}
        'lost source pair' {$bad.modules[2].sourcePairs=@('03A')}
        'fabricated runtime' {$bad.modules[0].execution='PASS'}
        'invalid dependency' {$bad.modules[0].dependsOn=@('M20')}
        'missing objective evidence' {$bad.modules[0].objectives[0].evidence=''}
        'changed handoff' {$bad.obligations[0].status='CLOSED'}
    }
    $rejected=$false
    try {Assert-Architecture $bad} catch {
        if ($_.Exception.Message -cin @('Invalid module set','Invalid source pair','Invalid dependency','Invalid objective','Changed handoff')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid architecture accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
Write-Host 'PHASE 02A PASS - 20 modules, 12 source pairs, 20 objectives, 7 open obligations, 6 negative cases; design only.'
