@{
 RootModule='SQLManiak.SQLServer.ConfigurationAudit.psm1'
 ModuleVersion='0.1.0'
 GUID='223d9c33-289d-47f1-b037-092ffc933ec5'
 Author='SQLManiak'
 Description='Read-only SQL Server configuration drift and approved baseline audit.'
 PowerShellVersion='7.4'
 CompatiblePSEditions=@('Core')
 FunctionsToExport=@('Get-SqlManiakSqlConfigurationInventory','New-SqlManiakSqlConfigurationObservation','Test-SqlManiakSqlConfigurationCompliance','Compare-SqlManiakSqlConfiguration','Export-SqlManiakSqlConfigurationSnapshot','Import-SqlManiakSqlConfigurationSnapshot','Export-SqlManiakSqlConfigurationReport')
 CmdletsToExport=@()
 VariablesToExport=@()
 AliasesToExport=@()
 PrivateData=@{PSData=@{Prerelease='preview'}}
}
