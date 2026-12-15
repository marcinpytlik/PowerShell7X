function New-SpnEvidenceObservation {
    [CmdletBinding()]
    param(
        [string] $Kind,
        [string] $HostName,
        [string] $Source,
        [string] $Status,
        [string] $Reason,
        [System.Collections.IDictionary] $Details = @{}
    )
    [pscustomobject][ordered]@{
        SchemaVersion = 3
        ObservationId = [guid]::NewGuid().ToString()
        ObservedUtc = [datetime]::UtcNow.ToString('o')
        Kind = $Kind
        HostName = $HostName
        Source = $Source
        Status = $Status
        Reason = $Reason
        Details = [pscustomobject] $Details
    }
}
