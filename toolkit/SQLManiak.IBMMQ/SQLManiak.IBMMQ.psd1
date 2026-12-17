@{
    RootModule = 'SQLManiak.IBMMQ.psm1'
    ModuleVersion = '0.2.0'
    GUID = 'b93589c2-9ec8-4aeb-8939-2902e27df684'
    Author = 'SQLManiak'
    Description = 'IBM MQ client discovery and explicit connection management (preview).'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')
    FunctionsToExport = @('Get-IBMMQClientInfo','Import-IBMMQLibrary','Connect-IBMMQ','Disconnect-IBMMQ','Test-IBMMQConnection')
    CmdletsToExport = @()
    AliasesToExport = @()
    VariablesToExport = @()
    PrivateData = @{ PSData = @{ Prerelease = 'preview'; Tags = @('IBMMQ','PowerShell','Messaging') } }
}
