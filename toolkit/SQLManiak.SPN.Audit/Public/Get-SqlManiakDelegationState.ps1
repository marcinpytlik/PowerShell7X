function Get-SqlManiakDelegationState {
    <#
    .SYNOPSIS
    Projects delegation observations from inventory snapshots offline.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [psobject[]] $Inventory
    )

    process {
        foreach ($item in $Inventory) {
            $d = $item.Delegation
            [pscustomobject][ordered]@{
                ObjectGuid = $item.ObjectGuid
                SamAccountName = $item.SamAccountName
                RequestedAccount = $item.RequestedAccount
                ReadStatus = $item.ReadStatus
                Source = $item.Source
                ObservedUtc = $item.ObservedUtc
                Server = $item.Server
                SearchBase = $item.SearchBase
                UacStatus = $d.UacStatus
                TrustedForDelegation = $d.TrustedForDelegation
                TrustedToAuthForDelegation = $d.TrustedToAuthForDelegation
                AccountNotDelegated = $d.AccountNotDelegated
                KcdStatus = $d.KcdStatus
                AllowedToDelegateTo = @($d.AllowedToDelegateTo)
                RbcdTargetStatus = $d.RbcdTargetStatus
            }
        }
    }
}
