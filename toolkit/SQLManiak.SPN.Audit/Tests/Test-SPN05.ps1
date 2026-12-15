#Requires -Version 7.6
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
& (Join-Path $PSScriptRoot 'Test-SPN04.ps1')
Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'SQLManiak.SPN.Audit.psd1') -Force

function Assert-Condition {
    param([bool] $Condition, [string] $Label)
    if (-not $Condition) { throw "SPN-05 failed: $Label" }
}

$fixtureRoot = Join-Path $PSScriptRoot 'Fixtures'
$inventory = @(Get-Content (Join-Path $fixtureRoot 'inventory-cases.json') -Raw | ConvertFrom-Json | Get-SqlManiakSpnInventory)
$observations = @(Get-Content (Join-Path $fixtureRoot 'evidence-cases.json') -Raw | ConvertFrom-Json)
$review = @(Get-Content (Join-Path $fixtureRoot 'review-cases.json') -Raw | ConvertFrom-Json -DateKind String)
$duplicates = $inventory | Get-SqlManiakSpnDuplicate
$asOf = [datetimeoffset] '2026-01-20T12:00:00Z'
$classification = @($inventory | Get-SqlManiakSpnEvidence -Observation $observations |
    Get-SqlManiakSpnClassification -Review $review -DuplicateSummary $duplicates -AsOfUtc $asOf)

# Synthetic injection input is display-only, never used as a host or command.
$injection = $classification[0] | Select-Object -Property *
$injection.RawSpn = '=1+1'
$markup = $classification[0] | Select-Object -Property *
$markup.RawSpn = '<script>alert(1)</script>'
$reportRows = @($classification) + @($injection,$markup)
$temp = Join-Path ([System.IO.Path]::GetTempPath()) ('sqlmaniak-spn05-' + [guid]::NewGuid().ToString('N'))
[void] [System.IO.Directory]::CreateDirectory($temp)

try {
    $htmlPath = Join-Path $temp 'report.html'
    $csvPath = Join-Path $temp 'report.csv'
    $jsonPath = Join-Path $temp 'report.json'
    $html = $reportRows | Export-SqlManiakSpnReport -Path $htmlPath -Format HTML
    $csv = $reportRows | Export-SqlManiakSpnReport -Path $csvPath -Format CSV
    $json = $reportRows | Export-SqlManiakSpnReport -Path $jsonPath -Format JSON
    foreach ($artifact in @($html,$csv,$json)) {
        Assert-Condition (Test-Path -LiteralPath $artifact.Path -PathType Leaf) 'file exists'
        Assert-Condition ($artifact.SHA256 -ceq (Get-FileHash -LiteralPath $artifact.Path -Algorithm SHA256).Hash) 'artifact digest'
    }

    $htmlText = Get-Content -LiteralPath $htmlPath -Raw
    Assert-Condition ($htmlText.Contains('&lt;script&gt;alert(1)&lt;/script&gt;')) 'HTML escaped'
    Assert-Condition (-not $htmlText.Contains('<script>')) 'no executable markup'
    $csvRows = @(Import-Csv -LiteralPath $csvPath)
    Assert-Condition ($csvRows.Count -eq $reportRows.Count) 'CSV row count'
    Assert-Condition ($csvRows[-2].RawSpn -ceq "'=1+1") 'CSV formula mitigation'
    $jsonReport = Get-Content -LiteralPath $jsonPath -Raw | ConvertFrom-Json -DateKind String
    Assert-Condition ($jsonReport.RowCounts.Total -eq $reportRows.Count) 'JSON total'
    Assert-Condition ($jsonReport.Classification[-2].RawSpn -ceq '=1+1') 'JSON exact input'
    Assert-Condition ($jsonReport.AdvisoryOnly -eq $true) 'advisory flag'
    $overwriteBlocked = $false
    try { $reportRows | Export-SqlManiakSpnReport -Path $jsonPath -Format JSON | Out-Null }
    catch { $overwriteBlocked = $true }
    Assert-Condition $overwriteBlocked 'refuse overwrite'
    Assert-Condition ($json.SHA256 -ceq (Get-FileHash -LiteralPath $jsonPath).Hash) 'existing report unchanged'

    $whatIfPath = Join-Path $temp 'whatif.json'
    $reportRows | Export-SqlManiakSpnReport -Path $whatIfPath -Format JSON -WhatIf | Out-Null
    Assert-Condition (-not (Test-Path -LiteralPath $whatIfPath)) 'WhatIf does not write'

    $beforePath = Join-Path $temp 'before.json'
    $afterPath = Join-Path $temp 'after.json'
    $inventory | Export-SqlManiakSpnSnapshot -Path $beforePath | Out-Null
    $before = Get-Content -LiteralPath $beforePath -Raw | ConvertFrom-Json -DateKind String
    $afterRows = @(($before.Inventory | ConvertTo-Json -Depth 30 | ConvertFrom-Json -DateKind String))
    $afterRows[0].Spns = @($afterRows[0].Spns | Where-Object RawSpn -ne 'HTTP/unused.example.test') +
        @('HTTP/new.example.test' | ConvertFrom-SqlManiakSpn)
    $afterRows[0].Delegation.TrustedForDelegation = $true
    $afterRows[1].SpnReadStatus = 'NotReturnedOrEmpty'
    $afterRows[1].Spns = @()
    $afterRows | Export-SqlManiakSpnSnapshot -Path $afterPath | Out-Null
    $after = Get-Content -LiteralPath $afterPath -Raw | ConvertFrom-Json -DateKind String
    $delta = Compare-SqlManiakSpnSnapshot -Before $before -After $after
    $first = $delta.Results | Where-Object AccountGuid -eq $before.Inventory[0].ObjectGuid
    $second = $delta.Results | Where-Object AccountGuid -eq $before.Inventory[1].ObjectGuid
    Assert-Condition ($first.SpnComparisonStatus -eq 'VisibleValuesCompared') 'comparable'
    Assert-Condition ($first.NewlyObserved.Count -eq 1 -and $first.NewlyObserved[0] -eq 'HTTP/new.example.test') 'new observation'
    Assert-Condition ($first.NoLongerObserved.Count -eq 1 -and $first.NoLongerObserved[0] -eq 'HTTP/unused.example.test') 'missing observation'
    Assert-Condition ($first.UacFlagDifferences.Count -eq 1) 'UAC delta'
    Assert-Condition ($second.SpnComparisonStatus -eq 'NotComparable' -and $second.NoLongerObserved.Count -eq 0) 'unreadable after is not removal'
    Assert-Condition ($delta.Completeness -eq 'NotAssessed' -and $delta.UnidentifiedRowCount -eq 2) 'partial scope'
    $dupeAfter = $after | Select-Object -Property *
    $dupeAfter.Inventory = @($after.Inventory) + @($after.Inventory[0])
    $dupeDelta = Compare-SqlManiakSpnSnapshot -Before $before -After $dupeAfter
    Assert-Condition (($dupeDelta.Results | Where-Object AccountGuid -eq $first.AccountGuid).SpnComparisonStatus -eq 'NotComparable') 'repeated owner not comparable'

    $packetPath = Join-Path $temp 'change-request.json'
    $packet = $classification | New-SqlManiakSpnChangeRequest -AsOfUtc $asOf -Path $packetPath
    Assert-Condition ($packet.CandidateCount -eq 1 -and $packet.BlockedCount -eq 0) 'one candidate'
    Assert-Condition ($packet.AdModificationAuthorized -eq $false -and $packet.Candidates[0].AdModificationAuthorized -eq $false) 'no approval'
    Assert-Condition (Test-Path -LiteralPath $packetPath -PathType Leaf) 'packet file'
    $candidate = $classification | Where-Object Decision -eq 'REMOVE-CANDIDATE'
    $blocked = @($candidate,$candidate) | New-SqlManiakSpnChangeRequest -AsOfUtc $asOf
    Assert-Condition ($blocked.CandidateCount -eq 0 -and $blocked.BlockedCount -eq 1) 'duplicate candidate blocked'
    $stale = $classification | New-SqlManiakSpnChangeRequest -AsOfUtc ($asOf.AddDays(60))
    Assert-Condition ($stale.CandidateCount -eq 0 -and $stale.BlockedCount -eq 1) 'stale candidate blocked'
}
finally {
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction Stop
}
Write-Output 'SPN-05: PASS (HTML/CSV/JSON, safe export, snapshots, advisory change packet, cleanup)'
