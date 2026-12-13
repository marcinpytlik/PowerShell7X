#Requires -Version 5.1
Set-StrictMode -Version Latest
function Get-ProbeModuleInventory {
    [CmdletBinding()]
    param()
    $ErrorActionPreference = 'Stop'
    $PSModuleAutoLoadingPreference = 'None'
    $loaded = @(Microsoft.PowerShell.Core\Get-Module)
    $before = @($loaded | ForEach-Object { $_.Name+'|'+$_.Version+'|'+$_.Path } | Sort-Object)
    # ListAvailable uses PowerShell's module discovery and export analysis.
    # No Import-Module, Test-ModuleManifest or invocation of exported commands.
    $available = @(Microsoft.PowerShell.Core\Get-Module -ListAvailable -ErrorAction Stop)
    $seen = @{}
    $inventory = @(foreach ($module in @($loaded)+@($available)) {
        $identity = $module.Name+'|'+$module.Version+'|'+$module.Path
        if ($seen.ContainsKey($identity)) { continue }
        $seen[$identity] = $true
        $exports = @(foreach ($command in $module.ExportedCommands.Values) {
            [pscustomobject]@{name=$command.Name;commandType=$command.CommandType.ToString()}
        })
        $editions = @()
        if ($null -ne $module.PSObject.Properties['CompatiblePSEditions']) {
            $editions = @($module.CompatiblePSEditions | Where-Object { $_ })
        }
        [pscustomobject]@{
            name=$module.Name;version=$module.Version.ToString()
            loaded=($before -contains $identity)
            compatiblePSEditions=$editions
            exports=@($exports | Sort-Object name,commandType)
            exportMetadataStatus=if ($exports.Count -gt 0) {'PRESENT'} else {'EMPTY_OR_UNRESOLVED'}
        }
    })
    $after = @(Microsoft.PowerShell.Core\Get-Module | ForEach-Object { $_.Name+'|'+$_.Version+'|'+$_.Path } | Sort-Object)
    if (($before -join [char]10) -cne ($after -join [char]10)) { throw 'Loaded module set changed during inventory' }
    return @($inventory | Sort-Object name,version,loaded)
}
function Add-ProbeModuleEvidence {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object[]]$Records,[Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Modules)
    $index = @{}
    foreach ($module in $Modules) {
        if ($module.loaded) { continue }
        foreach ($command in $module.exports) {
            if ($command.commandType -cnotin @('Alias','Function','Filter','Cmdlet','Configuration','Script','ExternalScript')) { continue }
            if (-not $index.ContainsKey($command.name)) { $index[$command.name] = [Collections.Generic.List[object]]::new() }
            $index[$command.name].Add([pscustomobject]@{name=$command.name;commandType=$command.commandType;moduleName=$module.name;moduleVersion=$module.version;moduleLoaded=$false;resolvedName=$null;source='MODULE_EXPORT_METADATA'})
        }
    }
    foreach ($record in $Records) {
        if ($record.discovery -ceq 'NOT_FOUND_IN_SCOPE' -and $index.ContainsKey($record.effectiveName)) {
            $matches = @($index[$record.effectiveName].ToArray())
            $record.matches = $matches
            if ($matches.Count -eq 1) { $record.discovery='FOUND_AVAILABLE_METADATA'; $record.reason='One available module export; importability not tested' }
            elseif ($matches.Count -gt 1) { $record.discovery='AMBIGUOUS'; $record.reason='Multiple available module exports; importability not tested' }
        }
        $record
    }
}
Export-ModuleMember -Function Get-ProbeModuleInventory,Add-ProbeModuleEvidence
