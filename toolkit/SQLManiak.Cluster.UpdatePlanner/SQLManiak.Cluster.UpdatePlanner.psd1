@{
    RootModule = 'SQLManiak.Cluster.UpdatePlanner.psm1'
    ModuleVersion = '0.2.0'
    GUID = '7c40d1f6-d372-4f69-96b5-c90ce1354d9a'
    Author = 'SQLManiak'
    Description = 'Read-only WSFC SQL Server FCI maintenance window proposals.'
    PowerShellVersion = '7.4'
    CompatiblePSEditions = @('Core')
    FunctionsToExport = @('Get-SqlManiakClusterObservation','New-SqlManiakClusterUpdatePlan','Get-SqlManiakClusterUpdateSchedule','Get-SqlManiakClusterSafetyObservation','Test-SqlManiakClusterSafetyEvidence','Add-SqlManiakClusterWindowsEvidence','Compare-SqlManiakClusterUpdateSchedule','Export-SqlManiakClusterUpdateSchedule')
    CmdletsToExport = @()
    AliasesToExport = @()
    VariablesToExport = @()
    PrivateData = @{PSData=@{Prerelease='preview';Tags=@('WSFC','SQLServer','Maintenance','Audit')}}
}
