function Get-SqlManiakSpnDuplicate {
    <#
    .SYNOPSIS
    Compares exact case-insensitive SPN strings across supplied owners only.
    .DESCRIPTION
    This is not a domain/forest duplicate scan or proof of uniqueness.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [psobject[]] $Inventory
    )

    begin {
        $groups = [System.Collections.Generic.Dictionary[string, object]]::new(
            [System.StringComparer]::OrdinalIgnoreCase)
        $snapshots = 0
        $unverified = 0
    }

    process {
        foreach ($item in $Inventory) {
            $snapshots++
            if ($item.ReadStatus -ne 'Observed' -or
                $item.SpnReadStatus -ne 'ValuesReturned' -or
                [string]::IsNullOrEmpty($item.ObjectGuid)) {
                $unverified++
            }
            if ([string]::IsNullOrEmpty($item.ObjectGuid)) { continue }

            foreach ($entry in $item.Spns) {
                # Compare raw text, even when the parser cannot interpret its shape.
                $raw = $entry.RawSpn
                if ([string]::IsNullOrEmpty($raw)) { continue }
                if (-not $groups.ContainsKey($raw)) {
                    $groups.Add($raw, [System.Collections.Generic.Dictionary[string, object]]::new(
                        [System.StringComparer]::OrdinalIgnoreCase))
                }
                $owners = $groups[$raw]
                if (-not $owners.ContainsKey($item.ObjectGuid)) {
                    $owners.Add($item.ObjectGuid, [pscustomobject]@{
                        ObjectGuid = $item.ObjectGuid
                        SamAccountName = $item.SamAccountName
                        DistinguishedName = $item.DistinguishedName
                        RawSpn = $raw
                    })
                }
            }
        }
    }

    end {
        $findings = @(
            foreach ($key in ($groups.Keys | Sort-Object)) {
                $owners = $groups[$key]
                if ($owners.Count -gt 1) {
                    [pscustomobject]@{
                        Spn = $key
                        OwnerCount = $owners.Count
                        Owners = @($owners.Values | Sort-Object ObjectGuid)
                        Status = 'ObservedDuplicateCandidate'
                    }
                }
            }
        )
        [pscustomobject]@{
            Scope = 'SuppliedSnapshotsOnly'
            DomainWideCompleteness = 'NotAssessed'
            SnapshotCount = $snapshots
            UnverifiedSnapshotCount = $unverified
            DuplicateCount = $findings.Count
            Findings = $findings
        }
    }
}
