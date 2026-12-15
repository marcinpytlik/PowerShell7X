Set-StrictMode -Version Latest

. (Join-Path $PSScriptRoot 'Public/ConvertFrom-SqlManiakSpn.ps1')
. (Join-Path $PSScriptRoot 'Private/New-SpnInventorySnapshot.ps1')
. (Join-Path $PSScriptRoot 'Public/Get-SqlManiakSpnInventory.ps1')
. (Join-Path $PSScriptRoot 'Public/Get-SqlManiakDelegationState.ps1')
. (Join-Path $PSScriptRoot 'Public/Get-SqlManiakSpnDuplicate.ps1')

. (Join-Path $PSScriptRoot 'Private/New-SpnEvidenceObservation.ps1')
. (Join-Path $PSScriptRoot 'Public/Resolve-SqlManiakSpnHost.ps1')
. (Join-Path $PSScriptRoot 'Public/Get-SqlManiakSpnComputer.ps1')
. (Join-Path $PSScriptRoot 'Public/Test-SqlManiakSpnEndpoint.ps1')
. (Join-Path $PSScriptRoot 'Public/Get-SqlManiakSpnEvidence.ps1')

. (Join-Path $PSScriptRoot 'Public/Get-SqlManiakSpnClassification.ps1')

Export-ModuleMember -Function @(
    'ConvertFrom-SqlManiakSpn'
    'Get-SqlManiakSpnInventory'
    'Get-SqlManiakDelegationState'
    'Get-SqlManiakSpnDuplicate'
    'Resolve-SqlManiakSpnHost'
    'Get-SqlManiakSpnComputer'
    'Test-SqlManiakSpnEndpoint'
    'Get-SqlManiakSpnEvidence'
    'Get-SqlManiakSpnClassification'
)
