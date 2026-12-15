function Compare-SqlManiakSpnSnapshot {
    <#
    .SYNOPSIS
    Compares visible SPN observations across two supplied JSON envelopes.
    .DESCRIPTION
    Missing owners, incomplete or empty/unreadable SPN observations are
    not comparable. Differences do not prove AD creation/deletion.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][psobject] $Before,
        [Parameter(Mandatory)][psobject] $After
    )
    foreach ($snapshot in @($Before,$After)) {
        if ($snapshot.SchemaVersion -ne 5 -or $snapshot.Kind -ne 'SpnInventorySnapshot') {
            throw 'Expected SPN-05 inventory snapshot schema 5.'
        }
    }
    $ids = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $maps = @(
        [System.Collections.Generic.Dictionary[string, object]]::new([System.StringComparer]::OrdinalIgnoreCase),
        [System.Collections.Generic.Dictionary[string, object]]::new([System.StringComparer]::OrdinalIgnoreCase)
    )
    $unknown = 0
    for ($i = 0; $i -lt 2; $i++) {
        $source = if ($i -eq 0) { $Before } else { $After }
        foreach ($row in $source.Inventory) {
            [guid] $id = [guid]::Empty
            if (-not [guid]::TryParse([string] $row.ObjectGuid, [ref] $id) -or $id -eq [guid]::Empty) {
                $unknown++
                continue
            }
            $key = $id.ToString()
            [void] $ids.Add($key)
            if (-not $maps[$i].ContainsKey($key)) {
                $maps[$i].Add($key, [System.Collections.Generic.List[object]]::new())
            }
            $maps[$i][$key].Add($row)
        }
    }

    $results = @(
        foreach ($key in ($ids | Sort-Object)) {
            $left = $null
            $right = $null
            if ($maps[0].ContainsKey($key) -and $maps[0][$key].Count -eq 1) { $left = $maps[0][$key][0] }
            if ($maps[1].ContainsKey($key) -and $maps[1][$key].Count -eq 1) { $right = $maps[1][$key][0] }
            $status = 'NotComparable'
            $appear = @()
            $missing = @()
            $flagDifferences = @()
            $flagStatus = 'NotComparable'
            if ($null -ne $left -and $null -ne $right -and
                $left.ReadStatus -eq 'Observed' -and $right.ReadStatus -eq 'Observed') {
                if ($left.SpnReadStatus -eq 'ValuesReturned' -and $right.SpnReadStatus -eq 'ValuesReturned') {
                    $a = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
                    $b = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
                    foreach ($spn in $left.Spns) { [void] $a.Add([string] $spn.RawSpn) }
                    foreach ($spn in $right.Spns) { [void] $b.Add([string] $spn.RawSpn) }
                    $appear = @($b | Where-Object { -not $a.Contains($_) } | Sort-Object)
                    $missing = @($a | Where-Object { -not $b.Contains($_) } | Sort-Object)
                    $status = 'VisibleValuesCompared'
                }
                if ($left.Delegation.UacStatus -eq 'Observed' -and $right.Delegation.UacStatus -eq 'Observed') {
                    $flagStatus = 'ObservedFlagsCompared'
                    $flagDifferences = @(
                        foreach ($name in @('TrustedForDelegation','TrustedToAuthForDelegation','AccountNotDelegated')) {
                            if ($left.Delegation.$name -ne $right.Delegation.$name) {
                                [pscustomobject]@{ Flag = $name; Before = $left.Delegation.$name; After = $right.Delegation.$name }
                            }
                        }
                    )
                }
            }
            [pscustomobject]@{
                AccountGuid = $key
                BeforeServer = if ($null -ne $left) { $left.Server } else { $null }
                AfterServer = if ($null -ne $right) { $right.Server } else { $null }
                BeforeSearchBase = if ($null -ne $left) { $left.SearchBase } else { $null }
                AfterSearchBase = if ($null -ne $right) { $right.SearchBase } else { $null }
                BeforeObservedUtc = if ($null -ne $left) { $left.ObservedUtc } else { $null }
                AfterObservedUtc = if ($null -ne $right) { $right.ObservedUtc } else { $null }
                SpnComparisonStatus = $status
                NewlyObserved = $appear
                NoLongerObserved = $missing
                UacComparisonStatus = $flagStatus
                UacFlagDifferences = $flagDifferences
            }
        }
    )
    [pscustomobject]@{
        SchemaVersion = 5
        Kind = 'ObservedSnapshotComparison'
        BeforeId = $Before.SnapshotId
        AfterId = $After.SnapshotId
        Scope = 'SuppliedVisibleValuesOnly'
        Completeness = 'NotAssessed'
        UnidentifiedRowCount = $unknown
        Results = $results
    }
}
