#Requires -Version 7.6
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-Phase01F3.ps1')
$root=Split-Path -Parent $PSScriptRoot
function Read-Json([string]$relative) {Get-Content -LiteralPath (Join-Path $root $relative) -Raw | ConvertFrom-Json -DateKind String}
$path='docs/modernization/consolidated-backlog.json'
$expectedPaths=[ordered]@{COMPAT='docs/compatibility/replacement-rules.json';SEC='docs/security/security-backlog.json';CLOUD='docs/cloud/cloud-backlog.json';LAB='docs/laboratory/lab-backlog.json'}
$expectedCounts=@{COMPAT=34;SEC=20;CLOUD=28;LAB=16}
$expectedHashes=@{COMPAT='05fb8f2b2cbdcea1aeadc6f1e4c6981afa1cbeb5';SEC='6ee9199ad4d343a3aebfba119b8ec214fe40a192';CLOUD='25ec735c56407d05b5ae5b15add8f61546850384';LAB='f7b1d0c515b405971c4cbcdbfacd08a6ac8e0167'}
$expected=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
foreach ($kind in $expectedPaths.Keys) {
    $source=Read-Json $expectedPaths[$kind]
    $blob=git -C $root rev-parse ('ee8f6d105291650619495153c154450b02a54aba:'+$expectedPaths[$kind])
    if ($LASTEXITCODE -ne 0 -or $blob -cne $expectedHashes[$kind]) {throw 'Baseline Git blob mismatch'}
    # Read raw Git bytes through a binary stream; do not use console code-page decoding.
    $psi=[Diagnostics.ProcessStartInfo]::new()
    $psi.FileName='git'
    $psi.WorkingDirectory=$root
    $psi.UseShellExecute=$false
    $psi.RedirectStandardOutput=$true
    $psi.RedirectStandardError=$true
    foreach ($arg in @('cat-file','blob',$blob)) {$psi.ArgumentList.Add($arg)}
    $process=[Diagnostics.Process]::new()
    $process.StartInfo=$psi
    $buffer=[IO.MemoryStream]::new()
    try {
        if (-not $process.Start()) {throw 'Git process failed to start'}
        $stderr=$process.StandardError.ReadToEndAsync()
        $process.StandardOutput.BaseStream.CopyTo($buffer)
        $process.WaitForExit()
        if ($process.ExitCode -ne 0) {throw "Git blob read failed: $kind $($stderr.GetAwaiter().GetResult())"}
        $baselineText=[Text.UTF8Encoding]::new($false,$true).GetString($buffer.ToArray())
        $baseline=$baselineText.TrimStart([char]0xFEFF) | ConvertFrom-Json -DateKind String
    } finally {
        $buffer.Dispose()
        $process.Dispose()
    }
    if (($source | ConvertTo-Json -Depth 40 -Compress) -cne ($baseline | ConvertTo-Json -Depth 40 -Compress)) {throw "Working source differs from baseline: $kind ($($expectedPaths[$kind]))"}
    Write-Host "Baseline source $kind PASS - $blob"
    $items=if ($kind -ceq 'COMPAT') {$source.rules} else {$source.tasks}
    if (@($items).Count -ne $expectedCounts[$kind]) {throw 'Source count mismatch'}
    foreach ($item in $items) {
        $id=if ($kind -ceq 'COMPAT') {$item.name.ToLowerInvariant()+'|'+$item.platform} else {$item.id}
        $expected.Add(($kind+':'+$id),$item)
    }
}
function Assert-Consolidated($a) {
    if ($a.schemaVersion -ne 1 -or $a.scope -cne 'CONSOLIDATED_MODERNIZATION_TRACEABILITY' -or $a.baselineCommit -cne 'ee8f6d105291650619495153c154450b02a54aba' -or $a.sources.Count -ne 4 -or $a.sourceEntries.Count -ne 98 -or $a.packages.Count -ne 14) {throw 'Invalid header'}
    $q=$a.compatibilityReconciliation
    if ($q.status -cne 'RECONCILED_REPORTED_LOCAL' -or $q.trackedRules -ne 34 -or $q.previousGeneratedProposals -ne 33 -or $q.previousUnknownCells -ne 369 -or $q.previousDependencyCells -ne 44 -or $q.previousContextReview -ne 41 -or $q.generatedArtifact -cne 'artifacts/phase-01c2d/modernization-backlog.json' -or [string]::IsNullOrWhiteSpace($q.note)) {throw 'Invalid reconciliation state'}
    $evidence=$q.evidence
    if ($evidence.acceptedCommit -cne '56fd2c3fe67c0517636559b1d1e2b3f3321ee85d' -or $evidence.upstreamCommit -cne 'd0057f27222e9084e9555e1f184831627e023908' -or $evidence.currentRulesSha256 -cne '3F2E6228315358EA40FD86A8B46E0AA8CF648A95CD1F5DD723E845C18E053218' -or $evidence.historicalRulesSha256 -cne $evidence.currentRulesSha256 -or $evidence.uniqueGeneratedKeys -ne 33 -or $evidence.onlyRules.Count -ne 1 -or $evidence.onlyRules[0] -cne 'restart-service|PS76_LINUX' -or $evidence.onlyGenerated.Count -ne 0 -or $evidence.sourceMatches -ne 0 -or $evidence.matrixMatches -ne 0 -or $evidence.additionalRulePackage -cne 'MWP05' -or $evidence.disposition -cne 'RETAIN_AS_EXTENSION_NOT_TESTED') {throw 'Invalid reconciliation evidence'}
    $extraPackage=@($a.packages | Where-Object id -CEQ 'MWP05')
    if ($extraPackage.Count -ne 1 -or @($extraPackage[0].sourceRefs | Where-Object {$_.source -ceq 'COMPAT' -and $_.id -ceq 'restart-service|PS76_LINUX'}).Count -ne 1) {throw 'Invalid reconciliation evidence'}
    $sources=@{}
    foreach ($s in $a.sources) {
        if ($s.id -cnotin $expectedPaths.Keys -or $sources.ContainsKey($s.id) -or $s.path -cne $expectedPaths[$s.id] -or $s.blobSha -cne $expectedHashes[$s.id] -or $s.count -ne $expectedCounts[$s.id]) {throw 'Invalid source descriptor'}
        $sources[$s.id]=$true
    }
    $entries=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($e in $a.sourceEntries) {
        $key=$e.source+':'+$e.id
        if (-not $expected.ContainsKey($key) -or -not $entries.Add($key)) {throw 'Invalid source identity'}
        $record=$expected[$key]
        if ($e.priority -cne $record.priority -or ($e.record | ConvertTo-Json -Depth 40 -Compress) -cne ($record | ConvertTo-Json -Depth 40 -Compress)) {throw 'Source record mismatch'}
    }
    $packages=@{}
    $mapped=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($p in $a.packages) {
        if ($p.id -cnotmatch '^MWP(?:0[1-9]|1[0-4])$' -or $packages.ContainsKey($p.id)) {throw 'Invalid package'}
        $packages[$p.id]=$true
        if ($p.status -cne 'PLANNED' -or $p.execution -cne 'NOT_TESTED') {throw 'Invalid execution status'}
        foreach ($k in @('title','scope','acceptance')) {if ([string]::IsNullOrWhiteSpace($p.$k)) {throw 'Missing package content'}}
        if ($p.sourceRefs.Count -eq 0) {throw 'Missing package content'}
        $priority='P2'
        foreach ($ref in $p.sourceRefs) {
            $key=$ref.source+':'+$ref.id
            if (-not $entries.Contains($key) -or -not $mapped.Add($key)) {throw 'Invalid primary mapping'}
            if ($expected[$key].priority -ceq 'P1') {$priority='P1'}
        }
        if ($p.priority -cne $priority) {throw 'Invalid priority'}
    }
    if ($mapped.Count -ne $expected.Count) {throw 'Incomplete traceability'}
}
$a=Read-Json $path
Assert-Consolidated $a
Write-Host '98 tracked source records, 14 packages, exact preservation and unique primary traceability PASS'
foreach ($case in @('wrong source blob','duplicate source','changed source record','duplicate mapping','missing mapping','unknown mapping','fabricated execution','wrong priority','fabricated reconciliation','changed reconciliation evidence')) {
    $bad=Read-Json $path
    switch ($case) {
        'wrong source blob' {$bad.sources[0].blobSha='wrong'}
        'duplicate source' {$bad.sourceEntries[1]=$bad.sourceEntries[0]}
        'changed source record' {$bad.sourceEntries[0].record.validation='changed'}
        'duplicate mapping' {$bad.packages[1].sourceRefs+=@($bad.packages[0].sourceRefs[0])}
        'missing mapping' {$bad.packages[0].sourceRefs=@($bad.packages[0].sourceRefs | Select-Object -Skip 1)}
        'unknown mapping' {$bad.packages[0].sourceRefs[0].id='UNKNOWN'}
        'fabricated execution' {$bad.packages[0].execution='PASS'}
        'wrong priority' {$bad.packages[0].priority='P2'}
        'fabricated reconciliation' {$bad.compatibilityReconciliation.status='VERIFIED'}
        'changed reconciliation evidence' {$bad.compatibilityReconciliation.evidence.sourceMatches=1}
    }
    $rejected=$false
    try {Assert-Consolidated $bad} catch {
        if ($_.Exception.Message -cin @('Invalid source descriptor','Invalid source identity','Source record mismatch','Invalid primary mapping','Incomplete traceability','Invalid execution status','Invalid priority','Invalid reconciliation state','Invalid reconciliation evidence')) {$rejected=$true} else {throw}
    }
    if (-not $rejected) {throw "Invalid consolidation accepted: $case"}
    Write-Host "Rejected: $case PASS"
}
Write-Host 'COMPATIBILITY RECONCILED_REPORTED_LOCAL - 33 matched keys, 1 retained extension rule; recorded evidence checked, historical artifacts not rerun.'
Write-Host 'PHASE 01G.1 PASS - 98 tracked source records, 14 packages, 10 negative cases; execution NOT_TESTED.'
