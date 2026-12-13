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
        $definitions = @($Aliases[$current])
        if ($definitions.Count -ne 1) { $state='AMBIGUOUS_ALIAS'; break }
        $definition = [string]$definitions[0]
        if ($definition -notmatch '^[A-Za-z0-9][A-Za-z0-9_.-]*$') { $state='COMPLEX_TARGET_DEFERRED'; break }
        $current=$definition
        $state='DEPTH_LIMIT'
    }
    [pscustomobject]@{state=$state;chain=@($chain.ToArray());terminal=$terminal}
}
function Get-ProbeCollision {
    param([string[]]$Types=@(),[int]$SessionCount=0,[int]$ApplicationCount=0,[int]$UniquePaths=0,[object[]]$Metadata=@())
    if ($UniquePaths -gt $ApplicationCount) { throw 'Invalid application counts' }
    if ($UniquePaths -gt 1) { return 'APPLICATION_PATH_COLLISION' }
    if ($ApplicationCount -gt $UniquePaths) { return 'APPLICATION_DUPLICATE_PATH' }
    if (@($Types | Sort-Object -Unique).Count -gt 1) { return 'COMMAND_TYPE_COLLISION' }
    if ($SessionCount -gt 1) { return 'SESSION_MULTIPLE_MATCHES' }
    if ($Metadata.Count -gt 1) {
        $names=@($Metadata | ForEach-Object {$_.moduleName} | Sort-Object -Unique)
        $versions=@($Metadata | ForEach-Object {$_.moduleName+'|'+$_.moduleVersion} | Sort-Object -Unique)
        if ($names.Count -gt 1) { return 'MULTIPLE_MODULES' }
        if ($versions.Count -gt 1) { return 'MULTIPLE_MODULE_VERSIONS' }
        return 'DUPLICATE_MODULE_IDENTITY'
    }
    return 'NONE'
}
function Get-ProbePathIdentity {
    param([Parameter(Mandatory)][string]$Path,[bool]$WindowsPath)
    # Caller supplies a full normalized path; this function only folds case and hashes.
    if ($WindowsPath) { $Path=$Path.ToUpperInvariant() }
    $sha=[Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Path))).Replace('-','') }
    finally { $sha.Dispose() }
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
            # Preserve competing definitions at every hop.
            if (-not $aliases.ContainsKey($cmd.Name)) { $aliases[$cmd.Name]=@() }
            $aliases[$cmd.Name]=@($aliases[$cmd.Name])+@($cmd.Definition)
        } else { $commands[$cmd.Name]=$true }
    }
    $index=@{}; foreach ($record in $Records) { $index.Add($record.key,$record) }
    $result=@(foreach ($row in $Rows) {
        $record=$index[$row.key]
        $original=[string]$row.canonicalName
        $alias=[pscustomobject]@{state='SKIPPED';chain=@();terminal=$null}
        $collision='NONE'; $types=@(); $applications=@(); $versionCount=0; $direct=@(); $apps=@(); $metadata=@()
        if ($row.classification -ne 'SCRIPT' -and $original -match '^[A-Za-z0-9][A-Za-z0-9_.-]*$') {
            $alias=Resolve-ProbeAlias -Name $original -Aliases $aliases -Commands $commands
            $direct=@($session | Where-Object Name -IEQ $original)
            $types=@($direct | ForEach-Object { $_.CommandType.ToString() } | Sort-Object -Unique)
            if ($row.classification -eq 'EXTERNAL_APPLICATION') {
                $apps=@(Microsoft.PowerShell.Core\Get-Command -Name $original -CommandType Application -All -ErrorAction SilentlyContinue)
                $paths=@{}
                $applications=@(foreach ($app in $apps) {
                    $path=[IO.Path]::GetFullPath($app.Path)
                    $digest=Get-ProbePathIdentity -Path $path -WindowsPath ([Environment]::OSVersion.Platform -eq [PlatformID]::Win32NT)
                    if (-not $paths.ContainsKey($digest)) {
                        $paths[$digest]=$true
                        [pscustomobject]@{name=$app.Name;pathIdentitySha256=$digest}
                    }
                })
            }
            $metadata=@($record.matches | Where-Object source -EQ 'MODULE_EXPORT_METADATA')
            $versions=@($metadata | ForEach-Object { $_.moduleName+'|'+$_.moduleVersion } | Sort-Object -Unique)
            $versionCount=$versions.Count
            $collision=Get-ProbeCollision -Types $types -SessionCount $direct.Count -ApplicationCount $apps.Count -UniquePaths $applications.Count -Metadata $metadata
        }
        $comparison='NOT_APPLICABLE'
        if ($row.classification -eq 'ALIAS') {
            $comparison=if ($alias.state -ne 'TARGET_IN_SESSION') {'UNRESOLVED'} elseif ($alias.terminal -ieq $row.effectiveName) {'EXPECTED_TARGET_MATCH'} else {'EXPECTED_TARGET_DIFFERS'}
        }
        [pscustomobject]@{key=$row.key;originalName=$original;effectiveName=$row.effectiveName;alias=$alias;aliasComparison=$comparison;sessionCommandTypes=$types;collision=$collision;moduleVersionIdentities=$versionCount;applications=$applications;sessionMatchCount=$direct.Count;applicationMatchCount=$apps.Count;precedence='NOT_EVALUATED';execution='NOT_TESTED'}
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
        if ($null -ne $row.PSObject.Properties['sessionMatchCount']) {
            $metadata=@($index[$row.key].matches | Where-Object source -EQ 'MODULE_EXPORT_METADATA')
            $expected=Get-ProbeCollision -Types $row.sessionCommandTypes -SessionCount $row.sessionMatchCount -ApplicationCount $row.applicationMatchCount -UniquePaths $row.applications.Count -Metadata $metadata
            if ($row.collision -cne $expected) { throw 'Collision evidence mismatch' }
            if ($row.aliasComparison -eq 'EXPECTED_TARGET_MATCH' -and ($row.alias.state -ne 'TARGET_IN_SESSION' -or $row.alias.terminal -ine $row.effectiveName)) { throw 'Alias comparison mismatch' }
        }
        foreach ($app in $row.applications) {
            if ($app.pathIdentitySha256 -notmatch '^[0-9A-F]{64}$') { throw 'Invalid application identity' }
        }
    }
    return $true
}
Export-ModuleMember -Function Resolve-ProbeAlias,Get-ProbeResolution,Assert-ProbeResolution,Get-ProbeCollision,Get-ProbePathIdentity
