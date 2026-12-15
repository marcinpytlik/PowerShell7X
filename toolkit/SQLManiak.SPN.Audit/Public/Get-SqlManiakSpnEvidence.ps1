function Get-SqlManiakSpnEvidence {
    <#
    .SYNOPSIS
    Correlates already collected observations with exact parsed SPN hosts.
    .DESCRIPTION
    No network calls, alias inference, port inference or removal decision.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [psobject[]] $Inventory,
        [AllowEmptyCollection()]
        [psobject[]] $Observation = @()
    )
    process {
        foreach ($snapshot in $Inventory) {
            foreach ($spn in $snapshot.Spns) {
                $matched = @(
                    if ($spn.ParseStatus -eq 'Parsed') {
                        foreach ($item in $Observation) {
                            if (-not [string]::Equals($spn.HostName, $item.HostName,
                                    [System.StringComparison]::OrdinalIgnoreCase)) { continue }
                            if ($item.Kind -eq 'TCP' -and
                                ($null -eq $spn.Port -or $spn.Port -ne $item.Details.Port)) {
                                continue
                            }
                            if ($item.Kind -in @('DNS','ADComputer','TCP','CMDB')) { $item }
                        }
                    }
                )
                [pscustomobject][ordered]@{
                    SchemaVersion = 3
                    AccountGuid = $snapshot.ObjectGuid
                    SnapshotReadStatus = $snapshot.ReadStatus
                    RawSpn = $spn.RawSpn
                    ParseStatus = $spn.ParseStatus
                    HostName = $spn.HostName
                    Port = $spn.Port
                    EvidenceCount = $matched.Count
                    CorrelationStatus = if ($spn.ParseStatus -ne 'Parsed') { 'UnsupportedSpn' }
                        elseif ($matched.Count -eq 0) { 'NoMatchingObservations' }
                        else { 'ObservationsAttached' }
                    Observations = $matched
                    Decision = 'INVESTIGATE'
                }
            }
        }
    }
}
