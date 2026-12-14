#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-Phase01F1.ps1')
$root=Split-Path -Parent $PSScriptRoot
$dir=Join-Path $root 'docs/laboratory'
$audit=Get-Content -LiteralPath (Join-Path $dir 'upstream-lab-audit.json') -Raw | ConvertFrom-Json -DateKind String
$path=Join-Path $dir 'lab-profiles.json'
$design=Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -DateKind String
function Assert-LabDesign($d) {
    if ($d.schemaVersion -ne 1 -or $d.scope -cne 'PROPOSED_LAB_ARCHITECTURE' -or $d.profiles.Count -ne 4 -or $d.mappings.Count -ne 12) {throw 'Invalid header'}
    $ids=@{}
    foreach ($p in $d.profiles) {
        if ($p.id -cnotin @('LAB-CORE','LAB-WINDOWS','LAB-CROSSPLATFORM','LAB-CLOUD') -or $ids.ContainsKey($p.id)) {throw 'Invalid profile'}
        $ids[$p.id]=$true
        if ($p.status -cne 'DESIGN_CANDIDATE' -or $p.execution -cne 'NOT_TESTED' -or $p.sizingBasis -cne 'PROPOSED_HOST_BUDGET_NOT_BENCHMARKED') {throw 'Invalid execution status'}
        if ($p.required -isnot [bool] -or $p.required -ne ($p.id -ceq 'LAB-CORE')) {throw 'Invalid profile'}
        if ($p.id -ceq 'LAB-CORE') {if ($p.dependsOn.Count -ne 0) {throw 'Invalid profile'}} elseif ($p.dependsOn.Count -ne 1 -or $p.dependsOn[0] -cne 'LAB-CORE') {throw 'Invalid profile'}
        foreach ($k in @('cpuLogical','ramGiB','freeDiskGiB')) {
            if ($p.min.$k -le 0 -or $p.recommended.$k -lt $p.min.$k) {throw 'Invalid sizing'}
        }
        foreach ($k in @('licensing','preflight','cleanup')) {if ([string]::IsNullOrWhiteSpace($p.$k)) {throw 'Missing profile gate'}}
        if ($p.components.Count -eq 0) {throw 'Missing profile gate'}
    }
    $n=$d.network
    if ($n.switchType -cne 'PRIVATE' -or $n.productionConnectivity -cne 'DENIED' -or $n.egress -cne 'DENIED_BY_DEFAULT' -or $null -ne $n.gateway -or $n.status -cne 'DESIGN_CANDIDATE') {throw 'Invalid isolation'}
    if ($n.cidr -cne '192.168.241.0/24' -or $n.domain -cne 'psx.test' -or $n.dhcpPool.first -cne '192.168.241.100' -or $n.dhcpPool.last -cne '192.168.241.149' -or $n.nodes.Count -ne 3) {throw 'Invalid topology'}
    $hosts=@{};$ips=@{}
    foreach ($v in $n.nodes) {
        if ($v.id -cnotin @('PSX-DC01','PSX-SRV01','PSX-CL01') -or $hosts.ContainsKey($v.id) -or $ips.ContainsKey($v.ip) -or $v.ip -cnotmatch '^192\.168\.241\.(10|20|30)$' -or $v.vcpu -le 0 -or $v.ramGiB -le 0 -or $v.diskGiB -le 0 -or $v.roles.Count -eq 0) {throw 'Invalid topology'}
        $hosts[$v.id]=$true;$ips[$v.ip]=$true
    }
    $seen=@{};$sec=@{};$cloud=@{}
    foreach ($m in $d.mappings) {
        $l=@($audit.labs | Where-Object id -CEQ $m.labId)
        if ($l.Count -ne 1 -or $seen.ContainsKey($m.labId)) {throw 'Invalid lab mapping'}
        $seen[$m.labId]=$true
        $primary=if ($m.labId -cin @('L09','L10')) {'LAB-CLOUD'} else {'LAB-WINDOWS'}
        if ($m.primaryProfile -cne $primary -or $m.fallbackProfile -cne 'LAB-CORE' -or [string]::IsNullOrWhiteSpace($m.fallbackScope)) {throw 'Invalid lab mapping'}
        if ($m.execution -cne 'NOT_TESTED') {throw 'Invalid execution status'}
        foreach ($k in @('dependencies','securityTasks','cloudTasks')) {
            if (($m.$k -join '|') -cne ($l[0].$k -join '|')) {throw 'Invalid traceability'}
        }
        foreach ($id in $m.securityTasks) {$sec[$id]=$true}
        foreach ($id in $m.cloudTasks) {$cloud[$id]=$true}
    }
    if ($sec.Count -ne 20 -or $cloud.Count -ne 28) {throw 'Invalid traceability'}
}
Assert-LabDesign $design
foreach ($case in @('duplicate profile','invalid sizing','production bridge','duplicate IP','wrong lab profile','missing cleanup','fabricated execution','missing traceability')) {
    $bad=Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -DateKind String
    switch ($case) {
        'duplicate profile' {$bad.profiles[1].id=$bad.profiles[0].id}
        'invalid sizing' {$bad.profiles[0].min.ramGiB=1000}
        'production bridge' {$bad.network.switchType='EXTERNAL'}
        'duplicate IP' {$bad.network.nodes[1].ip=$bad.network.nodes[0].ip}
        'wrong lab profile' {$bad.mappings[0].primaryProfile='LAB-CLOUD'}
        'missing cleanup' {$bad.profiles[0].cleanup=''}
        'fabricated execution' {$bad.profiles[0].execution='PASS'}
        'missing traceability' {$bad.mappings[0].securityTasks=@()}
    }
    $rejected=$false
    try {Assert-LabDesign $bad} catch {
        if ($_.Exception.Message -cin @('Invalid profile','Invalid sizing','Invalid isolation','Invalid topology','Invalid lab mapping','Missing profile gate','Invalid execution status','Invalid traceability')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid design accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
Write-Host 'PHASE 01F.2 PASS - 4 design profiles, 3 Windows VM roles, 12 lab mappings, 20 security tasks, 28 cloud tasks, 8 negative cases; execution NOT_TESTED.'
