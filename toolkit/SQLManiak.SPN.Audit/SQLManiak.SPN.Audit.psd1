@{
    RootModule = 'SQLManiak.SPN.Audit.psm1'
    ModuleVersion = '0.2.0'
    GUID = '3ea5b88a-3ca4-46ce-a0b4-40107819d320'
    Author = 'SQLManiak'
    Description = 'Read-only SPN inventory, delegation observations and duplicate comparison.'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')
    FunctionsToExport = @(
        'ConvertFrom-SqlManiakSpn'
        'Get-SqlManiakSpnInventory'
        'Get-SqlManiakDelegationState'
        'Get-SqlManiakSpnDuplicate'
    )
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()
}
