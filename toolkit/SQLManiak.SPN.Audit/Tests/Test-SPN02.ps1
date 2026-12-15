#Requires -Version 7.6
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
& (Join-Path $PSScriptRoot 'Test-SPN01.ps1')

$manifest = Join-Path (Split-Path $PSScriptRoot -Parent) 'SQLManiak.SPN.Audit.psd1'
Import-Module -Name $manifest -Force
$records = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Fixtures/inventory-cases.json') -Raw |
    ConvertFrom-Json

function Assert-Condition {
    param([bool] $Condition, [string] $Label)
    if (-not $Condition) { throw "SPN-02 failed: $Label" }
}

# No live provider call, including on Windows.
$inventory = @($records | Get-SqlManiakSpnInventory)
Assert-Condition ($inventory.Count -eq 4) 'one snapshot per record'
Assert-Condition ($inventory[0].Spns.Count -eq 3) 'preserve SPN repetitions'
Assert-Condition ($inventory[0].SpnReadStatus -eq 'ValuesReturned') 'SPN status'
Assert-Condition ($inventory[1].ObjectClass -eq 'computer') 'computer account'
Assert-Condition ($inventory[2].ObjectClass -eq 'msDS-GroupManagedServiceAccount') 'gMSA account'
Assert-Condition ($inventory[2].SpnReadStatus -eq 'NotReturnedOrEmpty') 'empty or inaccessible SPN'
Assert-Condition ($inventory[3].ReadStatus -eq 'Partial') 'missing GUID'
Assert-Condition ($inventory[3].Spns[1].ParseStatus -eq 'Unsupported') 'preserve unsupported SPN'
Assert-Condition ($inventory[3].Delegation.UacStatus -eq 'Unknown') 'invalid UAC'

$delegation = @($inventory | Get-SqlManiakDelegationState)
Assert-Condition ($delegation.Count -eq 4) 'delegation count'
Assert-Condition ($delegation[0].TrustedForDelegation -eq $false) 'observed disabled flag'
Assert-Condition ($delegation[0].TrustedToAuthForDelegation -eq $false) 'observed protocol-transition disabled'
Assert-Condition ($delegation[0].KcdStatus -eq 'NotReturnedOrEmpty') 'unknown KCD emptiness'
Assert-Condition ($delegation[1].TrustedForDelegation -eq $true) 'observed unconstrained bit'
Assert-Condition ($delegation[1].TrustedToAuthForDelegation -eq $true) 'observed protocol transition bit'
Assert-Condition ($delegation[1].AccountNotDelegated -eq $true) 'sensitive bit'
Assert-Condition ($delegation[1].AllowedToDelegateTo.Count -eq 1) 'KCD values'
Assert-Condition ($delegation[1].RbcdTargetStatus -eq 'DescriptorReturned') 'RBCD target descriptor observation'
Assert-Condition ($null -eq $delegation[2].TrustedForDelegation) 'missing flag remains unknown'
Assert-Condition ($null -eq $delegation[3].TrustedForDelegation) 'invalid flag remains unknown'

$summary = $inventory | Get-SqlManiakSpnDuplicate
Assert-Condition ($summary.Scope -eq 'SuppliedSnapshotsOnly') 'duplicate scope'
Assert-Condition ($summary.DomainWideCompleteness -eq 'NotAssessed') 'no forest-wide claim'
Assert-Condition ($summary.SnapshotCount -eq 4) 'snapshot count'
Assert-Condition ($summary.UnverifiedSnapshotCount -eq 2) 'partial observations'
Assert-Condition ($summary.DuplicateCount -eq 1) 'one candidate'
Assert-Condition ($summary.Findings[0].OwnerCount -eq 2) 'distinct owners'
Assert-Condition ($summary.Findings[0].Spn -ceq 'HTTP/pbirs.example.test') 'case-insensitive comparison'
$one = @($inventory[0], $inventory[0]) | Get-SqlManiakSpnDuplicate
Assert-Condition ($one.DuplicateCount -eq 0) 'same owner is not a duplicate'

$serialized = $inventory | ConvertTo-Json -Depth 10
Assert-Condition (-not $serialized.Contains('synthetic descriptor marker')) 'no raw descriptor leaked'
Assert-Condition ($serialized.Contains('NotReturnedOrEmpty')) 'status preserved in serialized results'

Write-Output 'SPN-02: PASS (offline inventory, delegation, duplicate candidates, unknown states)'
