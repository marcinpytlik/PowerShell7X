#Requires -Version 5.1
Set-StrictMode -Version Latest
function Resolve-ProbeAlias {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Name,[Parameter(Mandatory)][hashtable]$Aliases,[Parameter(Mandatory)][hashtable]$Commands)
    $chain = [Collections.Generic.List[string]]::new()
    $seen = @{}
    $current = $Name
    $state = 'NOT_ALIAS'
    $terminal = $null
    for ($i=0; $i -lt 32; $i++) {
        if ($seen.ContainsKey($current)) { $state='CYCLE'; break }
        $seen[$current]=$true
        $chain.Add($current)
        if (-not $Aliases.ContainsKey($current)) {
            if ($i -gt 0) {
                $terminal=$current
                $state=if ($Commands.ContainsKey($current)) {'TARGET_IN_SESSION'} else {'TARGET_NOT_IN_SESSION'}
            }
            break
        }
        $definition = [string]$Aliases[$current]
        if ($definition -notmatch '^[A-Za-z0-9][A-Za-z0-9_.-]*$') { $state='COMPLEX_TARGET_DEFERRED'; break }
        $current=$definition
        $state='DEPTH_LIMIT'
    }
    [pscustomobject]@{state=$state;chain=@($chain.ToArray());terminal=$terminal}
}
function Get-ProbeResolution {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object[]]$Rows,[Parameter(Mandatory)][object[]]$Records)
    $ErrorActionPreference='Stop'
    $PSModuleAutoLoadingPreference='None'
    $before=@(Microsoft.PowerShell.Core\Get-Module | ForEach-Object { $_.Name+'|'+$_.Version+'|'+$_.Path } | Sort-Object)
    $session=@(Microsoft.PowerShell.Core\Get-Command -ListImported -All -CommandType Alias,Function,Filter,Cmdlet)
    $aliases=@{}; $commands=@{}
    foreach ($cmd in $session) {
        if ($cmd.CommandType -eq 'Alias') {
            # First alias in engine enumeration; competing definitions are flagged below.
            if (-not $aliases.ContainsKey($cmd.Name)) { $aliases[$cmd.Name]=$cmd.Definition }
        } else { $commands[$cmd.Name]=$true }
    }
    $index=@{}; foreach ($record in $Records) { $index.Add($record.key,$record) }
    $result=@(foreach ($row in $Rows) {
        $record=$index[$row.key]
        $original=[string]$row.canonicalName
        $alias=[pscustomobject]@{state='SKIPPED';chain=@();terminal=$null}
        $collision='NONE'; $types=@(); $applications=@(); $versionCount=0
        if ($row.classification -ne 'SCRIPT' -and $original -match '^[A-Za-z0-9][A-Za-z0-9_.-]*$') {
            $alias=Resolve-ProbeAlias -Name $original -Aliases $aliases -Commands $commands
            $direct=@($session | Where-Object Name -IEQ $original)
            $types=@($direct | ForEach-Object { $_.CommandType.ToString() } | Sort-Object -Unique)
            if (@($direct | Where-Object CommandType -EQ 'Alias').Count -gt 1) {
                $alias=[pscustomobject]@{state='AMBIGUOUS_ALIAS';chain=@($original);terminal=$null}
            }
            if ($types.Count -gt 1) { $collision='COMMAND_TYPE_COLLISION' }
            elseif ($direct.Count -gt 1) { $collision='SESSION_MULTIPLE_MATCHES' }
            if ($row.classification -eq 'EXTERNAL_APPLICATION') {
                $apps=@(Microsoft.PowerShell.Core\Get-Command -Name $original -CommandType Application -All -ErrorAction SilentlyContinue)
                $paths=@{}
                $sha=[Security.Cryptography.SHA256]::Create()
                try {
                    $applications=@(foreach ($app in $apps) {
                        $path=[IO.Path]::GetFullPath($app.Path)
                        # Windows path comparison is case-insensitive; preserve case on Linux.
                        if ([Environment]::OSVersion.Platform -eq [PlatformID]::Win32NT) { $path=$path.ToUpperInvariant() }
                        $digest=[BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($path))).Replace('-','')
                        if (-not $paths.ContainsKey($digest)) {
                            $paths[$digest]=$true
                            [pscustomobject]@{name=$app.Name;pathIdentitySha256=$digest}
                        }
                    })
                } finally { $sha.Dispose() }
                if ($applications.Count -gt 1) { $collision='APPLICATION_PATH_COLLISION' }
                elseif ($apps.Count -gt $applications.Count) { $collision='APPLICATION_DUPLICATE_PATH' }
            }
            $metadata=@($record.matches | Where-Object source -EQ 'MODULE_EXPORT_METADATA')
            $versions=@($metadata | ForEach-Object { $_.moduleName+'|'+$_.moduleVersion } | Sort-Object -Unique)
            $versionCount=$versions.Count
            if ($metadata.Count -gt 1 -and $collision -eq 'NONE') {
                $moduleNames=@($metadata | ForEach-Object { $_.moduleName } | Sort-Object -Unique)
                $collision=if ($moduleNames.Count -gt 1) {'MULTIPLE_MODULES'} elseif ($versionCount -gt 1) {'MULTIPLE_MODULE_VERSIONS'} else {'DUPLICATE_MODULE_IDENTITY'}
            }
        }
        $comparison='NOT_APPLICABLE'
        if ($row.classification -eq 'ALIAS') {
            $comparison=if ($null -eq $alias.terminal) {'UNRESOLVED'} elseif ($alias.terminal -ieq $row.effectiveName) {'EXPECTED_TARGET_MATCH'} else {'EXPECTED_TARGET_DIFFERS'}
        }
        [pscustomobject]@{key=$row.key;originalName=$original;effectiveName=$row.effectiveName;alias=$alias;aliasComparison=$comparison;sessionCommandTypes=$types;collision=$collision;moduleVersionIdentities=$versionCount;applications=$applications;precedence='NOT_EVALUATED';execution='NOT_TESTED'}
    })
    $after=@(Microsoft.PowerShell.Core\Get-Module | ForEach-Object { $_.Name+'|'+$_.Version+'|'+$_.Path } | Sort-Object)
    if (($before -join [char]10) -cne ($after -join [char]10)) { throw 'Loaded module set changed during resolution' }
    return $result
}
function Assert-ProbeResolution {
    param([Parameter(Mandatory)]$Report)
    if ($Report.resolutionSchemaVersion -ne 1 -or $Report.resolution.Count -ne $Report.records.Count) { throw 'Resolution coverage mismatch' }
    $index=@{}; foreach ($record in $Report.records) { $index.Add($record.key,$record) }
    $seen=@{}
    foreach ($row in $Report.resolution) {
        if ($seen.ContainsKey($row.key) -or -not $index.ContainsKey($row.key) -or $row.effectiveName -cne $index[$row.key].effectiveName -or $row.execution -cne 'NOT_TESTED' -or $row.precedence -cne 'NOT_EVALUATED') { throw 'Invalid resolution record' }
        $seen[$row.key]=$true
        if ($row.alias.state -cnotin @('SKIPPED','NOT_ALIAS','CYCLE','DEPTH_LIMIT','COMPLEX_TARGET_DEFERRED','TARGET_IN_SESSION','TARGET_NOT_IN_SESSION','AMBIGUOUS_ALIAS')) { throw 'Invalid alias state' }
        if ($row.collision -cnotin @('NONE','COMMAND_TYPE_COLLISION','SESSION_MULTIPLE_MATCHES','APPLICATION_PATH_COLLISION','APPLICATION_DUPLICATE_PATH','MULTIPLE_MODULES','MULTIPLE_MODULE_VERSIONS','DUPLICATE_MODULE_IDENTITY')) { throw 'Invalid collision state' }
        foreach ($app in $row.applications) {
            if ($app.pathIdentitySha256 -notmatch '^[0-9A-F]{64}$') { throw 'Invalid application identity' }
        }
    }
    return $true
}
Export-ModuleMember -Function Resolve-ProbeAlias,Get-ProbeResolution,Assert-ProbeResolution
