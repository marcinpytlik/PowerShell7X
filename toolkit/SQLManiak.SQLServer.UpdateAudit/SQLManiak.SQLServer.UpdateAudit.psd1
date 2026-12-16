@{
    RootModule = 'SQLManiak.SQLServer.UpdateAudit.psm1'
    ModuleVersion = '0.1.0'
    GUID = 'e8478492-2313-4f11-8c43-2f46ac9018a7'
    Author = 'SQLManiak'
    Description = 'Read-only SQL Server build and component evidence audit.'
    PowerShellVersion = '7.4'
    CompatiblePSEditions = @('Core')
    FunctionsToExport = @('ConvertTo-SqlManiakSqlServerObservation','Get-SqlManiakSqlServerInventory','Get-SqlManiakSqlServerBatch','Get-SqlManiakSqlServerComponent','Resolve-SqlManiakSqlServerBuild','Import-SqlManiakSqlServerBaseline','Test-SqlManiakSqlServerCompliance','Compare-SqlManiakSqlServerFciNode','Export-SqlManiakSqlServerSnapshot','Import-SqlManiakSqlServerSnapshot','Compare-SqlManiakSqlServerSnapshot','Export-SqlManiakSqlServerReport')
    CmdletsToExport = @()
    AliasesToExport = @()
    VariablesToExport = @()
    PrivateData = @{PSData=@{Prerelease='preview';Tags=@('SQLServer','FCI','Windows','Audit')}}
}
