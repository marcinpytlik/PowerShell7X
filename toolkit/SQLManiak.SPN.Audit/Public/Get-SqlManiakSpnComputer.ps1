function Get-SqlManiakSpnComputer {
    <#
    .SYNOPSIS
    Looks for a visible AD computer with one exact host name in a selected scope.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9.-]{0,252}$')]
        [string] $HostName,
        [string] $Server,
        [string] $SearchBase,
        [switch] $Live
    )

    $details = [ordered]@{ Server = $Server; SearchBase = $SearchBase; MatchCount = $null; Objects = @() }
    $context = @{ Kind = 'ADComputer'; HostName = $HostName; Source = 'Get-ADObject' }
    if (-not $Live) {
        New-SpnEvidenceObservation @context -Status NotRequested -Reason LiveOptInRequired -Details $details
        return
    }
    if ($Server -notmatch '^[A-Za-z0-9][A-Za-z0-9.-]*$' -or
        [string]::IsNullOrWhiteSpace($SearchBase)) {
        throw 'Live ADComputer requires an explicit DC and SearchBase.'
    }
    if (-not $IsWindows) {
        New-SpnEvidenceObservation @context -Status Error -Reason ActiveDirectoryUnavailable -Details $details
        return
    }

    $name = $HostName.TrimEnd('.')
    # Parameter validation excludes LDAP filter metacharacters.
    $filter = if ($name.Contains('.')) {
        "(&(objectClass=computer)(dNSHostName=$name))"
    }
    else {
        "(&(objectClass=computer)(sAMAccountName=$name`$))"
    }
    try {
        Import-Module ActiveDirectory -ErrorAction Stop
        $objects = @(ActiveDirectory\Get-ADObject -LDAPFilter $filter -Server $Server `
            -SearchBase $SearchBase -SearchScope Subtree -ResultSetSize 2 `
            -Properties dNSHostName,sAMAccountName -ErrorAction Stop)
        $details.MatchCount = $objects.Count
        $details.Objects = @(
            foreach ($item in $objects) {
                $dns = $item.PSObject.Properties['dNSHostName']
                $sam = $item.PSObject.Properties['sAMAccountName']
                [pscustomobject]@{
                    ObjectGuid = [string] $item.ObjectGUID
                    DnsHostName = if ($null -ne $dns) { [string] $dns.Value } else { $null }
                    SamAccountName = if ($null -ne $sam) { [string] $sam.Value } else { $null }
                }
            }
        )
    }
    catch {
        $reason = if ($_.CategoryInfo.Category -eq 'PermissionDenied') { 'AccessDenied' } else { 'DirectoryReadFailed' }
        New-SpnEvidenceObservation @context -Status Error -Reason $reason -Details $details
        return
    }

    switch ($objects.Count) {
        0 { New-SpnEvidenceObservation @context -Status NotObserved -Reason NoVisibleComputerMatch -Details $details }
        1 { New-SpnEvidenceObservation @context -Status Observed -Reason ExactComputerMatch -Details $details }
        default { New-SpnEvidenceObservation @context -Status Unknown -Reason MultipleVisibleMatches -Details $details }
    }
}
