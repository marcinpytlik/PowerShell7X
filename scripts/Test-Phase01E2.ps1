#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-Phase01E1.ps1')
$root=Split-Path -Parent $PSScriptRoot
$inventory=Get-Content -LiteralPath (Join-Path $root 'docs/audit/upstream-inventory.json') -Raw | ConvertFrom-Json -DateKind String
$path=Join-Path $root 'docs/cloud/m365-audit.json'
$audit=Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -DateKind String
function Assert-M365Audit($a) {
    if ($a.schemaVersion -ne 1 -or $a.scope -cne 'STATIC_M10_DESIGN_AUDIT' -or $a.upstreamCommit -cne $inventory.upstream.commit -or $a.sources.Count -ne 2 -or $a.findings.Count -ne 16 -or $a.permissions.Count -ne 12) {throw 'Invalid header'}
    $seen=@{}
    foreach ($s in $a.sources) {
        $f=@($inventory.files | Where-Object {$_.module -ceq 'M10' -and $_.path -ceq $s.path -and $_.blobSha -ceq $s.blobSha -and $_.kind -ceq $s.kind})
        if ($f.Count -ne 1 -or $seen.ContainsKey($s.path)) {throw 'Invalid source'}
        $seen.Add($s.path,$s.blobSha)
    }
    $ids=@{};$coverage=@{}
    foreach ($f in $a.findings) {
        if ($f.id -cnotmatch '^M365(?:0[1-9]|1[0-6])$' -or $ids.ContainsKey($f.id) -or $f.priority -cnotin @('P1','P2') -or $f.area -cnotin @('IDENTITY','GRAPH','HOST','LICENSING','EXCHANGE','SHAREPOINT','TEAMS','CLEANUP')) {throw 'Invalid finding'}
        $ids.Add($f.id,$true)
        if (-not $seen.ContainsKey($f.source.path) -or $seen[$f.source.path] -cne $f.source.blobSha -or $f.source.line -lt 1) {throw 'Invalid source'}
        if ($f.status -cne 'PROPOSED' -or $f.execution -cne 'NOT_TESTED') {throw 'Invalid execution status'}
        if ($f.securityTask -cnotin @('SBK15','SBK16','SBK17')) {throw 'Invalid security mapping'}
        $coverage[$f.securityTask]=$true
        foreach ($k in @('observation','recommendation')) {if ([string]::IsNullOrWhiteSpace($f.$k)) {throw 'Missing finding content'}}
    }
    if ($coverage.Count -ne 3 -or @($a.findings | Where-Object priority -CEQ 'P1').Count -ne 15) {throw 'Invalid coverage'}
    $ids=@{}
    foreach ($p in $a.permissions) {
        if ($p.id -cnotmatch '^MP(?:0[1-9]|1[0-2])$' -or $ids.ContainsKey($p.id) -or $p.status -cne 'CANDIDATE_NOT_VALIDATED' -or $p.owner -cnotin @('Student','Instructor')) {throw 'Invalid permission candidate'}
        $ids.Add($p.id,$true)
        $ref=$a.references.PSObject.Properties[$p.source]
        if ($null -eq $ref -or $ref.Value -cnotmatch '^https://learn\.microsoft\.com/') {throw 'Invalid reference'}
        foreach ($k in @('operation','permissionCandidate','roleCandidate','area')) {if ([string]::IsNullOrWhiteSpace($p.$k)) {throw 'Missing permission content'}}
        if ($p.id -ceq 'MP08' -and $p.owner -cne 'Instructor') {throw 'Invalid privilege owner'}
    }
}
Assert-M365Audit $audit
foreach ($case in @('wrong source','duplicate finding','fabricated execution','wrong security mapping','fabricated permission validation','student privilege assignment')) {
    $bad=Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -DateKind String
    switch ($case) {
        'wrong source' {$bad.sources[0].blobSha='wrong'}
        'duplicate finding' {$bad.findings[1].id=$bad.findings[0].id}
        'fabricated execution' {$bad.findings[0].execution='PASS'}
        'wrong security mapping' {$bad.findings[0].securityTask='SBK99'}
        'fabricated permission validation' {$bad.permissions[0].status='VERIFIED'}
        'student privilege assignment' {$bad.permissions[7].owner='Student'}
    }
    $rejected=$false
    try {Assert-M365Audit $bad} catch {
        if ($_.Exception.Message -cin @('Invalid source','Invalid finding','Invalid execution status','Invalid security mapping','Invalid permission candidate','Invalid privilege owner')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid audit accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
Write-Host 'PHASE 01E.2 PASS - 2 sources, 16 findings, 12 permission candidates, 6 negative cases; execution NOT_TESTED.'
