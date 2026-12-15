function New-SqlManiakSpnChangeRequest {
    <#
    .SYNOPSIS
    Builds a non-executable review packet for independently approved AD changes.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [AllowEmptyCollection()][psobject[]] $Classification,
        [datetimeoffset] $AsOfUtc = [datetimeoffset]::UtcNow,
        [string] $Path
    )
    begin {
        $groups = [System.Collections.Generic.Dictionary[string, object]]::new([System.StringComparer]::OrdinalIgnoreCase)
        $blocked = [System.Collections.Generic.List[object]]::new()
    }
    process {
        foreach ($row in $Classification) {
            if ($row.SchemaVersion -ne 4 -or $row.AdModificationAuthorized -isnot [bool] -or
                $row.AdModificationAuthorized -or $row.Decision -notin @('KEEP','INVESTIGATE','REMOVE-CANDIDATE')) {
                throw 'Expected valid non-authorizing SPN-04 classification.'
            }
            [guid] $id = [guid]::Empty
            if (-not [guid]::TryParse([string] $row.AccountGuid, [ref] $id) -or $id -eq [guid]::Empty -or
                [string]::IsNullOrWhiteSpace([string] $row.RawSpn)) {
                if ($row.Decision -eq 'REMOVE-CANDIDATE') {
                    $blocked.Add([pscustomobject]@{ RawSpn = $row.RawSpn; Reason = 'InvalidIdentity' })
                }
                continue
            }
            $key = "$id|$($row.RawSpn)"
            if (-not $groups.ContainsKey($key)) { $groups.Add($key, [System.Collections.Generic.List[object]]::new()) }
            $groups[$key].Add($row)
        }
    }
    end {
        $candidates = @(
            foreach ($key in ($groups.Keys | Sort-Object)) {
                $items = $groups[$key]
                $selected = @($items | Where-Object Decision -eq 'REMOVE-CANDIDATE')
                if ($selected.Count -eq 0) { continue }
                $row = $selected[0]
                $reason = $null
                if ($items.Count -ne 1) { $reason = 'RepeatedOrConflictingClassification' }
                elseif ($row.ReasonCode -ne 'DocumentedRetirement' -or
                    $row.RequiresIndependentAdApproval -isnot [bool] -or
                    -not $row.RequiresIndependentAdApproval -or $null -eq $row.Review -or
                    $row.ParseStatus -ne 'Parsed' -or $row.SnapshotReadStatus -ne 'Observed') {
                    $reason = 'InvalidCandidate'
                }
                elseif ([string]::IsNullOrWhiteSpace([string] $row.Review.OwnerConfirmationReference) -or
                    [string]::IsNullOrWhiteSpace([string] $row.Review.ServiceEvidenceReference) -or
                    [string]::IsNullOrWhiteSpace([string] $row.Review.DependencyEvidenceReference)) {
                    $reason = 'MissingCandidateReferences'
                }
                else {
                    [datetimeoffset] $reviewed = [datetimeoffset]::MinValue
                    [datetimeoffset] $evaluated = [datetimeoffset]::MinValue
                    [int] $age = 0
                    if (-not [datetimeoffset]::TryParse([string] $row.Review.ReviewedUtc,[ref] $reviewed) -or
                        -not [datetimeoffset]::TryParse([string] $row.EvaluatedUtc,[ref] $evaluated) -or
                        -not [int]::TryParse([string] $row.MaxReviewAgeDays,[ref] $age) -or
                        $age -lt 1 -or $age -gt 365 -or $reviewed -gt $evaluated -or
                        $evaluated -gt $AsOfUtc -or $reviewed -lt $AsOfUtc.AddDays(-$age)) {
                        $reason = 'StaleOrInvalidClassification'
                    }
                }
                if ($null -ne $reason) {
                    $blocked.Add([pscustomobject]@{ RawSpn = $row.RawSpn; AccountGuid = $row.AccountGuid; Reason = $reason })
                    continue
                }
                [pscustomobject]@{
                    AccountGuid = $row.AccountGuid
                    RawSpn = $row.RawSpn
                    Review = $row.Review
                    EvaluatedUtc = $row.EvaluatedUtc
                    Reason = $row.ReasonCode
                    AdModificationAuthorized = $false
                }
            }
        )
        $packet = [pscustomobject]@{
            SchemaVersion = 5
            Kind = 'AdChangeReviewPacket'
            EvaluatedUtc = $AsOfUtc.ToUniversalTime().ToString('o')
            ApprovalStatus = 'IndependentAdApprovalRequired'
            AdModificationAuthorized = $false
            CandidateCount = $candidates.Count
            BlockedCount = $blocked.Count
            Candidates = $candidates
            Blocked = @($blocked.ToArray())
            Instructions = 'Reverify current ownership, service retirement and dependencies. Seek independent AD approval; retain rollback evidence. No executable commands.'
        }
        if (-not [string]::IsNullOrWhiteSpace($Path) -and $PSCmdlet.ShouldProcess($Path, 'Create advisory change review packet')) {
            $content = $packet | ConvertTo-Json -Depth 30 -WarningAction Stop
            $artifact = Write-SpnAuditArtifact -Path $Path -Content $content -Extension '.json'
            $packet | Add-Member -NotePropertyName Artifact -NotePropertyValue $artifact
        }
        $packet
    }
}
