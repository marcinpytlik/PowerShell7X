#Requires -Version 7.6
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
& (Join-Path $PSScriptRoot 'Test-SPN06.ps1')
$demo = Join-Path (Split-Path $PSScriptRoot -Parent) 'Demos/Invoke-SpnAuditDemo.ps1'
$temp = Join-Path ([System.IO.Path]::GetTempPath()) ('sqlmaniak-spn07-' + [guid]::NewGuid().ToString('N'))
[void] [System.IO.Directory]::CreateDirectory($temp)
try {
    $result = & $demo -OutputDirectory $temp
    if ($result.Scenario -ne 'SyntheticTrainingOnly' -or $result.AdModificationAuthorized -ne $false -or
        $result.InventoryCount -ne 2 -or $result.Classification.Count -ne 7) { throw 'Demo result contract failed.' }
    if (@($result.Classification | Where-Object Decision -eq 'KEEP').Count -ne 2 -or
        @($result.Classification | Where-Object Decision -eq 'INVESTIGATE').Count -ne 4 -or
        @($result.Classification | Where-Object Decision -eq 'REMOVE-CANDIDATE').Count -ne 1) { throw 'Demo decision counts failed.' }
    if ($result.DuplicateSummary.DuplicateCount -ne 1 -or $result.Packet.CandidateCount -ne 1 -or
        $result.Packet.BlockedCount -ne 0 -or $result.Packet.AdModificationAuthorized -ne $false -or
        $result.Packet.Candidates[0].RawSpn -cne 'HTTP/retired.example.test') { throw 'Demo advisory scope failed.' }
    $delta = $result.SimulatedDelta.Results | Where-Object AccountGuid -eq '11111111-1111-4111-8111-111111111111'
    if ($delta.SpnComparisonStatus -ne 'VisibleValuesCompared' -or $delta.NoLongerObserved.Count -ne 1 -or
        $delta.NoLongerObserved[0] -cne 'HTTP/retired.example.test' -or $delta.NewlyObserved.Count -ne 0) { throw 'Simulated delta failed.' }
    if ($result.Artifacts.Count -ne 6 -or @(Get-ChildItem -LiteralPath $temp -File).Count -ne 6) { throw 'Artifact count failed.' }
    foreach ($artifact in $result.Artifacts) {
        if ((Get-FileHash -LiteralPath $artifact.Path -Algorithm SHA256).Hash -cne $artifact.SHA256) { throw 'Artifact digest failed.' }
    }
    $report = Get-Content -LiteralPath (Join-Path $temp 'training-report.json') -Raw | ConvertFrom-Json -DateKind String
    if ($report.RowCounts.Total -ne 7 -or -not $report.AdvisoryOnly) { throw 'Serialized report failed.' }
    $repeatBlocked = $false
    try { & $demo -OutputDirectory $temp | Out-Null }
    catch { $repeatBlocked = $true }
    if (-not $repeatBlocked) { throw 'Demo must refuse nonempty directory.' }
}
finally {
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction Stop
}
Write-Output 'SPN-07: PASS (synthetic PBIRS scenario, 7 decisions, 6 artifacts, digest, simulated delta, no approval, cleanup; live integration NOT RUN)'
