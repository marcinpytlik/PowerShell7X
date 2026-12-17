@{
 RootModule='SQLManiak.SQLServer.HealthCheck.psm1'
 ModuleVersion='0.1.0'
 GUID='af08cf48-ead6-4e8d-a5af-1df4d25bbb3d'
 Author='SQLManiak'
 Description='Read-only pre/post maintenance evidence preview.'
 PowerShellVersion='7.4'
 CompatiblePSEditions=@('Core')
 FunctionsToExport=@('Get-SqlManiakSqlHealthInventory','New-SqlManiakSqlHealthObservation','Test-SqlManiakSqlHealth','Compare-SqlManiakSqlHealth','Export-SqlManiakSqlHealthSnapshot','Import-SqlManiakSqlHealthSnapshot','Export-SqlManiakSqlHealthReport')
 CmdletsToExport=@()
 VariablesToExport=@()
 AliasesToExport=@()
 PrivateData=@{PSData=@{Prerelease='preview'}}
}
