#Requires -Version 7.6
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
& (Join-Path $PSScriptRoot 'Test-SPN03.ps1')
Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'SQLManiak.SPN.Audit.psd1') -Force

function Assert-Decision {
    param([object] $Result, [string] $Decision, [string] $Reason)
    if ($Result.Decision -cne $Decision -or $Result.ReasonCode -cne $Reason -or
        $Result.AdModificationAuthorized -ne $false -or
        $Result.RequiresIndependentAdApproval -ne ($Decision -eq 'REMOVE-CANDIDATE')) {
        throw "SPN-04: expected $Decision / $Reason; got $($Result.Decision) / $($Result.ReasonCode)"
    }
}

function New-TestReview {
    param([object] $Row, [string] $State = 'Retired')
    [pscustomobject]@{
        AccountGuid = $Row.AccountGuid
        RawSpn = $Row.RawSpn
        ServiceState = $State
        Reviewer = 'synthetic-reviewer'
        ReviewedUtc = '2026-01-15T12:00:00Z'
        OwnerConfirmed = $true
        OwnerConfirmationReference = 'LAB-OWNER-001'
        ServiceEvidenceReference = 'LAB-SERVICE-001'
        DependencyEvidenceReference = 'LAB-DEPENDENCY-001'
        AliasesChecked = $true
        ClusterDependenciesChecked = $true
        ConsumersChecked = $true
        DuplicateOwnershipChecked = $true
        ResidualInfrastructureExplanation = ''
    }
}

$records = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Fixtures/inventory-cases.json') -Raw | ConvertFrom-Json
$inventory = @($records | Get-SqlManiakSpnInventory)
$observations = @(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Fixtures/evidence-cases.json') -Raw | ConvertFrom-Json)
$rows = @($inventory | Get-SqlManiakSpnEvidence -Observation $observations)
$asOf = [datetimeoffset] '2026-01-20T12:00:00Z'
$target = $rows[1]
$active = $rows[0]

Assert-Decision (Get-SqlManiakSpnClassification -Evidence $target -AsOfUtc $asOf) 'INVESTIGATE' 'NoMatchingReview'
$review = New-TestReview $target
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $target -Review $review -AsOfUtc $asOf) 'REMOVE-CANDIDATE' 'DocumentedRetirement'

$review = New-TestReview $active 'Active'
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $active -Review $review -AsOfUtc $asOf) 'KEEP' 'ConfirmedActiveService'
$review.ServiceEvidenceReference = ''
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $active -Review $review -AsOfUtc $asOf) 'INVESTIGATE' 'MissingActiveServiceEvidence'

foreach ($field in @('AliasesChecked','ClusterDependenciesChecked','ConsumersChecked','DuplicateOwnershipChecked')) {
    $review = New-TestReview $target
    $review.$field = $false
    Assert-Decision (Get-SqlManiakSpnClassification -Evidence $target -Review $review -AsOfUtc $asOf) 'INVESTIGATE' 'IncompleteRetirementEvidence'
}
$review = New-TestReview $target
$review.ConsumersChecked = 'true'
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $target -Review $review -AsOfUtc $asOf) 'INVESTIGATE' 'IncompleteRetirementEvidence'
$review = New-TestReview $target
$review.DependencyEvidenceReference = ''
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $target -Review $review -AsOfUtc $asOf) 'INVESTIGATE' 'IncompleteRetirementEvidence'
$review = New-TestReview $target
$review.OwnerConfirmed = $false
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $target -Review $review -AsOfUtc $asOf) 'INVESTIGATE' 'MissingOwnerConfirmation'
$review = New-TestReview $target
$review.OwnerConfirmationReference = ''
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $target -Review $review -AsOfUtc $asOf) 'INVESTIGATE' 'MissingOwnerConfirmation'

$review = New-TestReview $target
$review.ReviewedUtc = '2025-11-01T12:00:00Z'
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $target -Review $review -AsOfUtc $asOf) 'INVESTIGATE' 'ExpiredReview'
$review.ReviewedUtc = '2026-01-21T12:00:00Z'
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $target -Review $review -AsOfUtc $asOf) 'INVESTIGATE' 'FutureReview'
$review.ReviewedUtc = '2026-01-19T12:00:00'
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $target -Review $review -AsOfUtc $asOf) 'INVESTIGATE' 'InvalidReviewTimestamp'

$review = New-TestReview $target
$review.AccountGuid = $rows[3].AccountGuid
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $target -Review $review -AsOfUtc $asOf) 'INVESTIGATE' 'NoMatchingReview'
$review = New-TestReview $target
$review.RawSpn = 'HTTP/wrong.example.test'
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $target -Review $review -AsOfUtc $asOf) 'INVESTIGATE' 'NoMatchingReview'
$review = New-TestReview $target
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $target -Review @($review,(New-TestReview $target 'Active')) -AsOfUtc $asOf) 'INVESTIGATE' 'MultipleMatchingReviews'

$review = New-TestReview $active
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $active -Review $review -AsOfUtc $asOf) 'INVESTIGATE' 'UnexplainedPositiveInfrastructure'
$review.ResidualInfrastructureExplanation = 'LAB: shared infrastructure retained, specific service withdrawn.'
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $active -Review $review -AsOfUtc $asOf) 'REMOVE-CANDIDATE' 'DocumentedRetirement'
$duplicates = $inventory | Get-SqlManiakSpnDuplicate
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $active -Review $review -DuplicateSummary $duplicates -AsOfUtc $asOf) 'INVESTIGATE' 'DuplicateOwnershipConflict'

Assert-Decision (Get-SqlManiakSpnClassification -Evidence $rows[6] -AsOfUtc $asOf) 'INVESTIGATE' 'UnverifiedOwnerOrSnapshot'
$unsupported = $target | Select-Object -Property *
$unsupported.ParseStatus = 'Unsupported'
Assert-Decision (Get-SqlManiakSpnClassification -Evidence $unsupported -AsOfUtc $asOf) 'INVESTIGATE' 'UnsupportedSpn'

$review = @(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Fixtures/review-cases.json') -Raw | ConvertFrom-Json -DateKind String)
$results = @($rows | Get-SqlManiakSpnClassification -Review $review -DuplicateSummary $duplicates -AsOfUtc $asOf)
if ($results.Count -ne $rows.Count -or @($results | Where-Object Decision -eq 'REMOVE-CANDIDATE').Count -ne 1) {
    throw 'SPN-04: pipeline lost rows or unexpected candidate count.'
}
if (@($results | Where-Object AdModificationAuthorized).Count -ne 0) { throw 'SPN-04: authorization flag set.' }

Write-Output 'SPN-04: PASS (manual evidence, freshness, scope, conflicts, no automatic approval)'
