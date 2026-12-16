@{
    RootModule = 'SQLManiak.Windows.UpdateAudit.psm1'
    ModuleVersion = '0.7.0'
    GUID = '704f2b1f-e145-4844-99ce-f526c1f86ebc'
    Author = 'SQLManiak'
    Description = 'Read-only Windows update inventory and source-aware evidence export.'
    PowerShellVersion = '7.4'
    CompatiblePSEditions = @('Core')
    FunctionsToExport = @('Get-SqlManiakWindowsUpdateInventory', 'Export-SqlManiakWindowsUpdateReport', 'Get-SqlManiakWindowsUpdateBatch', 'Export-SqlManiakWindowsUpdateSnapshot', 'Import-SqlManiakWindowsUpdateSnapshot', 'Compare-SqlManiakWindowsUpdateSnapshot', 'Import-SqlManiakWindowsUpdateBaseline', 'Test-SqlManiakWindowsUpdateCompliance', 'Compare-SqlManiakWindowsUpdateFciNode', 'Export-SqlManiakWindowsUpdateHtmlReport')
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()
    PrivateData = @{ PSData = @{ Prerelease = 'preview'; Tags = @('Windows', 'Updates', 'Audit', 'CIM') } }
}
