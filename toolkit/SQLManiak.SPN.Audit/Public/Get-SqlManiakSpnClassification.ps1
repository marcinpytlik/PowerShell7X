function Get-SqlManiakSpnClassification {
    <#
    .SYNOPSIS
    Classifies SPNs using supplied evidence and explicit, scoped manual reviews.
    .DESCRIPTION
    No network, directory modification, command generation or approval is
    performed. REMOVE-CANDIDATE is a recommendation for independent review.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [psobject[]] $Evidence,
        [AllowEmptyCollection()]
        [psobject[]] $Review = @(),
        [AllowNull()]
        [psobject] $DuplicateSummary,
        [datetimeoffset] $AsOfUtc = [datetimeoffset]::UtcNow,
        [ValidateRange(1,365)]
        [int] $MaxReviewAgeDays = 30
    )

    begin {
        function Get-ReviewField {
            param([object] $Record, [string] $Name)
            if ($null -eq $Record) { return $null }
            $property = $Record.PSObject.Properties[$Name]
            if ($null -ne $property) { return ,$property.Value }
            return $null
        }

        function Get-ReviewString {
            param([object] $Record, [string] $Name)
            $value = Get-ReviewField $Record $Name
            if ($value -is [string]) { return $value }
            return $null
        }

        function Test-ReviewReference {
            param([object] $Record, [string] $Name)
            $value = Get-ReviewField $Record $Name
            return ($value -is [string] -and -not [string]::IsNullOrWhiteSpace($value))
        }

        function Test-ReviewFlag {
            param([object] $Record, [string] $Name)
            $value = Get-ReviewField $Record $Name
            return ($value -is [bool] -and $value)
        }

        $duplicateSpns = [System.Collections.Generic.HashSet[string]]::new(
            [System.StringComparer]::OrdinalIgnoreCase)
        if ($null -ne $DuplicateSummary) {
            if ($DuplicateSummary.Scope -ne 'SuppliedSnapshotsOnly') {
                throw 'Expected a scoped SPN-02 duplicate summary.'
            }
            foreach ($finding in $DuplicateSummary.Findings) {
                if ($finding.Status -eq 'ObservedDuplicateCandidate') {
                    [void] $duplicateSpns.Add([string] $finding.Spn)
                }
            }
        }
        $evaluationTime = $AsOfUtc.ToUniversalTime()
    }

    process {
        foreach ($row in $Evidence) {
            $decision = 'INVESTIGATE'
            $reason = 'NoMatchingReview'
            $selectedReview = $null
            $reviewedUtc = $null
            [guid] $ownerId = [guid]::Empty
            $ownerValid = [guid]::TryParse([string] $row.AccountGuid, [ref] $ownerId) -and
                $ownerId -ne [guid]::Empty
            $positiveInfra = @($row.Observations | Where-Object {
                $_.Kind -in @('DNS','ADComputer','TCP') -and $_.Status -eq 'Observed'
            }).Count -gt 0

            if (-not $ownerValid -or $row.SnapshotReadStatus -ne 'Observed') {
                $reason = 'UnverifiedOwnerOrSnapshot'
            }
            elseif ($row.ParseStatus -ne 'Parsed') {
                $reason = 'UnsupportedSpn'
            }
            elseif ($duplicateSpns.Contains([string] $row.RawSpn)) {
                $reason = 'DuplicateOwnershipConflict'
            }
            else {
                $matchingReviews = @(
                    foreach ($candidate in $Review) {
                        [guid] $candidateId = [guid]::Empty
                        $reviewGuid = Get-ReviewField $candidate 'AccountGuid'
                        $reviewSpn = Get-ReviewField $candidate 'RawSpn'
                        if ([guid]::TryParse([string] $reviewGuid, [ref] $candidateId) -and
                            $candidateId -eq $ownerId -and $reviewSpn -is [string] -and
                            [string]::Equals($row.RawSpn, $reviewSpn, [System.StringComparison]::OrdinalIgnoreCase)) {
                            $candidate
                        }
                    }
                )
                if ($matchingReviews.Count -gt 1) {
                    $reason = 'MultipleMatchingReviews'
                }
                elseif ($matchingReviews.Count -eq 1) {
                    $selectedReview = $matchingReviews[0]
                    $rawTime = Get-ReviewField $selectedReview 'ReviewedUtc'
                    [datetimeoffset] $parsedTime = [datetimeoffset]::MinValue
                    # Require an explicit UTC date. Use ConvertFrom-Json -DateKind String
                    # for JSON reviews; do not silently infer a local time zone.
                    $validTime = $rawTime -is [string] -and
                        $rawTime -match '\A\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,7})?(Z|\+00:00)\z' -and
                        [datetimeoffset]::TryParse($rawTime,
                            [System.Globalization.CultureInfo]::InvariantCulture,
                            [System.Globalization.DateTimeStyles]::None, [ref] $parsedTime)
                    if (-not $validTime) {
                        $reason = 'InvalidReviewTimestamp'
                    }
                    else {
                        $reviewedUtc = $parsedTime.ToUniversalTime().ToString('o')
                        if ($parsedTime -gt $evaluationTime) {
                            $reason = 'FutureReview'
                        }
                        elseif ($parsedTime -lt $evaluationTime.AddDays(-$MaxReviewAgeDays)) {
                            $reason = 'ExpiredReview'
                        }
                        elseif (-not (Test-ReviewReference $selectedReview 'Reviewer') -or
                            -not (Test-ReviewReference $selectedReview 'OwnerConfirmationReference') -or
                            -not (Test-ReviewFlag $selectedReview 'OwnerConfirmed')) {
                            $reason = 'MissingOwnerConfirmation'
                        }
                        else {
                            $serviceState = Get-ReviewString $selectedReview 'ServiceState'
                            if ($serviceState -is [string] -and $serviceState -ceq 'Active') {
                                if (Test-ReviewReference $selectedReview 'ServiceEvidenceReference') {
                                    $decision = 'KEEP'
                                    $reason = 'ConfirmedActiveService'
                                }
                                else { $reason = 'MissingActiveServiceEvidence' }
                            }
                            elseif ($serviceState -is [string] -and $serviceState -ceq 'Retired') {
                                if (-not (Test-ReviewReference $selectedReview 'ServiceEvidenceReference') -or
                                    -not (Test-ReviewReference $selectedReview 'DependencyEvidenceReference') -or
                                    -not (Test-ReviewFlag $selectedReview 'AliasesChecked') -or
                                    -not (Test-ReviewFlag $selectedReview 'ClusterDependenciesChecked') -or
                                    -not (Test-ReviewFlag $selectedReview 'ConsumersChecked') -or
                                    -not (Test-ReviewFlag $selectedReview 'DuplicateOwnershipChecked')) {
                                    $reason = 'IncompleteRetirementEvidence'
                                }
                                elseif ($positiveInfra -and
                                    -not (Test-ReviewReference $selectedReview 'ResidualInfrastructureExplanation')) {
                                    $reason = 'UnexplainedPositiveInfrastructure'
                                }
                                else {
                                    $decision = 'REMOVE-CANDIDATE'
                                    $reason = 'DocumentedRetirement'
                                }
                            }
                            else { $reason = 'UnconfirmedServiceState' }
                        }
                    }
                }
            }

            # Return only the explicitly supplied review reference fields,
            # not arbitrary properties (e.g. accidentally supplied secrets).
            $reviewSummary = $null
            if ($null -ne $selectedReview) {
                $reviewSummary = [pscustomobject][ordered]@{
                    Reviewer = Get-ReviewString $selectedReview 'Reviewer'
                    ServiceState = Get-ReviewString $selectedReview 'ServiceState'
                    OwnerConfirmationReference = Get-ReviewString $selectedReview 'OwnerConfirmationReference'
                    ServiceEvidenceReference = Get-ReviewString $selectedReview 'ServiceEvidenceReference'
                    DependencyEvidenceReference = Get-ReviewString $selectedReview 'DependencyEvidenceReference'
                    ResidualInfrastructureExplanation = Get-ReviewString $selectedReview 'ResidualInfrastructureExplanation'
                    ReviewedUtc = $reviewedUtc
                }
            }
            [pscustomobject][ordered]@{
                SchemaVersion = 4
                EvaluatedUtc = $evaluationTime.ToString('o')
                MaxReviewAgeDays = $MaxReviewAgeDays
                AccountGuid = $row.AccountGuid
                RawSpn = $row.RawSpn
                HostName = $row.HostName
                Port = $row.Port
                ParseStatus = $row.ParseStatus
                SnapshotReadStatus = $row.SnapshotReadStatus
                EvidenceCount = $row.EvidenceCount
                Observations = @($row.Observations)
                PositiveInfrastructureObserved = $positiveInfra
                DuplicateSummarySupplied = ($null -ne $DuplicateSummary)
                Decision = $decision
                ReasonCode = $reason
                Review = $reviewSummary
                AdModificationAuthorized = $false
                RequiresIndependentAdApproval = ($decision -eq 'REMOVE-CANDIDATE')
            }
        }
    }
}
