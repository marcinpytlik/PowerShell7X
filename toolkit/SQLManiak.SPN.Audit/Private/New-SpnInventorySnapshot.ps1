function New-SpnInventorySnapshot {
    [CmdletBinding()]
    param(
        [AllowNull()][object] $Record,
        [AllowNull()][string] $RequestedAccount,
        [string] $Source,
        [AllowNull()][string] $Server,
        [AllowNull()][string] $SearchBase,
        [string] $ReadStatus = 'Observed',
        [AllowNull()][string] $Reason
    )

    # Do not expose, serialize, or retain the raw AD record in the result.
    $result = [ordered]@{
        SchemaVersion = 2
        Source = $Source
        ObservedUtc = [datetime]::UtcNow.ToString('o')
        Server = $Server
        SearchBase = $SearchBase
        RequestedAccount = $RequestedAccount
        ReadStatus = $ReadStatus
        Reason = $Reason
        ObjectGuid = $null
        DistinguishedName = $null
        SamAccountName = $null
        ObjectClass = $null
        SpnReadStatus = 'Unknown'
        Spns = @()
        Delegation = [pscustomobject][ordered]@{
            UacStatus = 'Unknown'
            TrustedForDelegation = $null
            TrustedToAuthForDelegation = $null
            AccountNotDelegated = $null
            KcdStatus = 'Unknown'
            AllowedToDelegateTo = @()
            RbcdTargetStatus = 'Unknown'
        }
    }

    if ($ReadStatus -eq 'Observed' -and $null -ne $Record) {
        foreach ($name in @('DistinguishedName','SamAccountName','ObjectClass')) {
            $p = $Record.PSObject.Properties[$name]
            if ($null -ne $p -and $null -ne $p.Value) {
                $result[$name] = [string] $p.Value
            }
        }

        $p = $Record.PSObject.Properties['ObjectGUID']
        [guid] $id = [guid]::Empty
        if ($null -ne $p -and [guid]::TryParse([string] $p.Value, [ref] $id) -and
            $id -ne [guid]::Empty) {
            $result.ObjectGuid = $id.ToString()
        }
        else {
            $result.ReadStatus = 'Partial'
            $result.Reason = 'MissingOrInvalidObjectGuid'
        }

        $p = $Record.PSObject.Properties['servicePrincipalName']
        if ($null -ne $p -and $null -ne $p.Value) {
            $values = @($p.Value | Where-Object { $null -ne $_ } | ForEach-Object { [string] $_ })
            if ($values.Count -gt 0) {
                $result.SpnReadStatus = 'ValuesReturned'
                $result.Spns = @($values | ConvertFrom-SqlManiakSpn)
            }
        }
        if ($result.SpnReadStatus -eq 'Unknown') {
            # AD may omit empty or unreadable attributes. No proof of absence.
            $result.SpnReadStatus = 'NotReturnedOrEmpty'
        }

        $d = $result.Delegation
        $p = $Record.PSObject.Properties['userAccountControl']
        [uint32] $flags = 0
        if ($null -ne $p -and $null -ne $p.Value -and
            [uint32]::TryParse([string] $p.Value, [ref] $flags)) {
            $d.UacStatus = 'Observed'
            $d.TrustedForDelegation = ($flags -band 0x80000) -ne 0
            $d.AccountNotDelegated = ($flags -band 0x100000) -ne 0
            $d.TrustedToAuthForDelegation = ($flags -band 0x1000000) -ne 0
        }

        $p = $Record.PSObject.Properties['msDS-AllowedToDelegateTo']
        if ($null -ne $p -and $null -ne $p.Value) {
            $d.AllowedToDelegateTo = @($p.Value |
                Where-Object { $null -ne $_ } |
                ForEach-Object { [string] $_ })
        }
        $d.KcdStatus = if ($d.AllowedToDelegateTo.Count -gt 0) {
            'ValuesReturned'
        } else { 'NotReturnedOrEmpty' }

        # RBCD is inbound on this resource. A returned descriptor is not
        # proof of effective authorization. Do not retain its contents.
        $p = $Record.PSObject.Properties['msDS-AllowedToActOnBehalfOfOtherIdentity']
        $d.RbcdTargetStatus = if ($null -ne $p -and $null -ne $p.Value -and
            @($p.Value).Count -gt 0) {
            'DescriptorReturned'
        } else { 'NotReturnedOrEmpty' }
    }

    [pscustomobject] $result
}
