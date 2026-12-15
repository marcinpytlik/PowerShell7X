Set-StrictMode -Version Latest

. (Join-Path $PSScriptRoot 'Public/ConvertFrom-SqlManiakSpn.ps1')
. (Join-Path $PSScriptRoot 'Private/New-SpnInventorySnapshot.ps1')
. (Join-Path $PSScriptRoot 'Public/Get-SqlManiakSpnInventory.ps1')
. (Join-Path $PSScriptRoot 'Public/Get-SqlManiakDelegationState.ps1')
. (Join-Path $PSScriptRoot 'Public/Get-SqlManiakSpnDuplicate.ps1')

Export-ModuleMember -Function @(
    'ConvertFrom-SqlManiakSpn'
    'Get-SqlManiakSpnInventory'
    'Get-SqlManiakDelegationState'
    'Get-SqlManiakSpnDuplicate'
)
