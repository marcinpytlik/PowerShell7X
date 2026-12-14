#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
& (Join-Path $PSScriptRoot 'Test-Phase01D1.ps1')
$dir=Join-Path $root 'docs/security'
$audit=Get-Content -LiteralPath (Join-Path $dir 'security-audit.json') -Raw | ConvertFrom-Json -DateKind String
$baseline=Get-Content -LiteralPath (Join-Path $dir 'security-baseline.json') -Raw | ConvertFrom-Json -DateKind String
$md=Get-Content -LiteralPath (Join-Path $dir 'SECURITY-BASELINE.md') -Raw
function Assert-Baseline($value) {
    if ($value.schemaVersion -ne 1 -or $value.scope -cne 'COURSE_DESIGN_BASELINE' -or $value.standards.Count -ne 14) {throw 'Baseline header mismatch'}
    $ids=@{};$coverage=@{}
    foreach ($s in $value.standards) {
        if ($s.id -cnotmatch '^SB(?:0[1-9]|1[0-4])$' -or $ids.ContainsKey($s.id) -or $s.status -cne 'DESIGN_BASELINE' -or $s.execution -cne 'NOT_TESTED') {throw 'Invalid standard identity or status'}
        $ids.Add($s.id,$true)
        foreach ($field in @('title','rationale','required','prohibited','demo','gate')) {
            if ($s.$field -isnot [string] -or [string]::IsNullOrWhiteSpace($s.$field)) {throw 'Missing standard content'}
        }
        if ($s.findings.Count -lt 1 -or @($s.findings | Sort-Object -Unique).Count -ne $s.findings.Count) {throw 'Invalid finding coverage'}
        foreach ($id in $s.findings) {
            if ($id -cnotin $audit.findings.id) {throw 'Unknown finding'}
            $coverage[$id]=$true
        }
        foreach ($key in $s.sources) {
            $p=$value.references.PSObject.Properties[$key]
            if ($null -eq $p -or $p.Value -cnotmatch '^https://learn\.microsoft\.com/') {throw 'Invalid reference'}
        }
        if ($s.id -cne 'SB14' -and $s.sources.Count -eq 0) {throw 'Missing reference'}
        if (-not $md.Contains("## $($s.id) -".Replace(' -',' '+[char]0x2014))) {throw 'Missing Markdown standard'}
    }
    if ($coverage.Count -ne $audit.findings.Count) {throw 'Incomplete finding coverage'}
}
Assert-Baseline $baseline
Write-Host '14 standards, 20 findings covered PASS'
foreach ($case in @('unknown finding','duplicate standard','fabricated execution','invalid reference')) {
    $bad=Get-Content -LiteralPath (Join-Path $dir 'security-baseline.json') -Raw | ConvertFrom-Json -DateKind String
    switch ($case) {
        'unknown finding' {$bad.standards[0].findings[0]='SEC99'}
        'duplicate standard' {$bad.standards[1].id=$bad.standards[0].id}
        'fabricated execution' {$bad.standards[0].execution='PASS'}
        'invalid reference' {$bad.standards[0].sources[0]='UNKNOWN'}
    }
    $rejected=$false
    try {Assert-Baseline $bad} catch {
        if ($_.Exception.Message -cin @('Unknown finding','Invalid standard identity or status','Invalid reference')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid baseline accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
Write-Host 'PHASE 01D.2 PASS - 14 design standards, 20 findings covered, 4 negative cases; execution NOT_TESTED.'
