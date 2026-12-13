#Requires -Version 5.1
Set-StrictMode -Version Latest
function Get-ProbeDiscoveryRecords {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object[]]$Rows)
    $ErrorActionPreference = 'Stop'
    $PSModuleAutoLoadingPreference = 'None'
    $before = @(Microsoft.PowerShell.Core\Get-Module | ForEach-Object { $_.Name+'|'+$_.Version+'|'+$_.Path } | Sort-Object)
    # Enumerate only imported session commands; never use candidate names as code.
    $session = @(Microsoft.PowerShell.Core\Get-Command -ListImported -All -CommandType Alias,Function,Filter,Cmdlet)
    $records = @(foreach ($row in $Rows) {
        $matches = @()
        $name = [string]$row.effectiveName
        $status = 'NOT_FOUND_IN_SCOPE'; $reason = 'No exact match in imported session scope'
        if ($row.classification -eq 'SCRIPT' -or $name -notmatch '^[A-Za-z0-9][A-Za-z0-9_.-]*$') {
            $status = 'SKIPPED'; $reason = 'Script, qualified name or non-simple name deferred'
        } else {
            try {
                if ($row.classification -eq 'EXTERNAL_APPLICATION') {
                    $commands = @(Microsoft.PowerShell.Core\Get-Command -Name $name -CommandType Application -All -ErrorAction SilentlyContinue)
                    $reason = 'No application found in process PATH'
                } else {
                    $commands = @($session | Where-Object Name -IEQ $name)
                }
                $matches = @(foreach ($cmd in $commands) {
                    $module = $cmd.Module
                    $moduleName = if ($null -ne $module) { $module.Name } else { $null }
                    $moduleVersion = if ($null -ne $module) { $module.Version.ToString() } else { $null }
                    $resolved = $null
                    # Do not dereference ResolvedCommand: alias resolution is a later phase.
                    $source = if ($cmd.CommandType -eq 'Application') {'APPLICATION_PATH'} else {'SESSION_COMMAND_TABLE'}
                    [pscustomobject]@{name=$cmd.Name;commandType=$cmd.CommandType.ToString();moduleName=$moduleName;moduleVersion=$moduleVersion;moduleLoaded=($null -ne $module);resolvedName=$resolved;source=$source}
                })
                if ($matches.Count -eq 1) { $status='FOUND_LOADED'; $reason='One match in discovery scope' }
                elseif ($matches.Count -gt 1) { $status='AMBIGUOUS'; $reason='Multiple matches in discovery scope' }
            } catch {
                $matches=@(); $status='ERROR'; $reason='Discovery exception; details omitted'
            }
        }
        [pscustomobject]@{key=$row.key;effectiveName=$name;discovery=$status;execution='NOT_TESTED';matches=$matches;reason=$reason}
    })
    $after = @(Microsoft.PowerShell.Core\Get-Module | ForEach-Object { $_.Name+'|'+$_.Version+'|'+$_.Path } | Sort-Object)
    if (($before -join [char]10) -cne ($after -join [char]10)) { throw 'Loaded module set changed during discovery' }
    return $records
}
Export-ModuleMember -Function Get-ProbeDiscoveryRecords
