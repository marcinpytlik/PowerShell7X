@{
    RootModule = 'SQLManiak.IBMMQ.psm1'
    ModuleVersion = '0.1.0'
    GUID = 'b93589c2-9ec8-4aeb-8939-2902e27df684'
    Author = 'SQLManiak'
    Description = 'IBM MQ client discovery and explicit load probe (preview).'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')
    FunctionsToExport = @('Get-IBMMQClientInfo','Import-IBMMQLibrary')
    CmdletsToExport = @()
    AliasesToExport = @()
    VariablesToExport = @()
    PrivateData = @{ PSData = @{ Prerelease = 'preview'; Tags = @('IBMMQ','PowerShell','Messaging') } }
}
