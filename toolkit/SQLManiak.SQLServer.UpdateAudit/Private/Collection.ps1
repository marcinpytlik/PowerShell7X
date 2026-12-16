$script:SqlAuditEngineQuery=@'
SELECT
 CONVERT(nvarchar(128),SERVERPROPERTY('ServerName')) AS ServerName,
 CONVERT(nvarchar(128),SERVERPROPERTY('MachineName')) AS MachineName,
 CONVERT(nvarchar(128),SERVERPROPERTY('ComputerNamePhysicalNetBIOS')) AS PhysicalNode,
 CONVERT(nvarchar(128),SERVERPROPERTY('InstanceName')) AS InstanceName,
 CONVERT(nvarchar(128),SERVERPROPERTY('ProductVersion')) AS ProductVersion,
 CONVERT(nvarchar(128),SERVERPROPERTY('ProductLevel')) AS ProductLevel,
 CONVERT(nvarchar(128),SERVERPROPERTY('ProductUpdateLevel')) AS ProductUpdateLevel,
 CONVERT(nvarchar(128),SERVERPROPERTY('ProductUpdateReference')) AS ProductUpdateReference,
 CONVERT(nvarchar(128),SERVERPROPERTY('ProductBuildType')) AS ProductBuildType,
 CONVERT(nvarchar(128),SERVERPROPERTY('Edition')) AS Edition,
 CONVERT(int,SERVERPROPERTY('EngineEdition')) AS EngineEdition,
 CONVERT(int,SERVERPROPERTY('IsClustered')) AS IsClustered,
 CONVERT(int,SERVERPROPERTY('IsHadrEnabled')) AS IsHadrEnabled;
'@
$script:SqlAuditAgQuery=@'
SELECT CONVERT(nvarchar(128),SERVERPROPERTY('ServerName')) AS ServerName,
 CONVERT(nvarchar(128),SERVERPROPERTY('ComputerNamePhysicalNetBIOS')) AS PhysicalNode,
 CONVERT(nvarchar(128),ag.name) AS GroupName,
 CONVERT(nvarchar(256),ar.replica_server_name) AS ReplicaServerName,
 CONVERT(nvarchar(60),ars.role_desc) AS LocalRole,
 CONVERT(nvarchar(60),ars.operational_state_desc) AS OperationalState
FROM sys.availability_groups AS ag
JOIN sys.availability_replicas AS ar ON ar.group_id=ag.group_id
JOIN sys.dm_hadr_availability_replica_states AS ars ON ars.replica_id=ar.replica_id
WHERE ars.is_local=1;
'@

function Get-SqlAuditProperty {
    param([AllowNull()][object]$Item,[string]$Name)
    if ($null -ne $Item -and $null -ne $Item.PSObject.Properties[$Name]) {
        $value=$Item.PSObject.Properties[$Name].Value
        if ($null -ne $value -and $value -isnot [DBNull]) {return $value}
    }
}
function Get-SqlAuditText {
    param([object]$Item,[string]$Name)
    $v=Get-SqlAuditProperty $Item $Name
    if ($v -is [string] -and -not [string]::IsNullOrWhiteSpace($v)) {return $v}
}
function Test-SqlAuditBuild {
    param([AllowNull()][object]$Build)
    if ($Build -isnot [string] -or $Build -cnotmatch '^\d{1,5}\.\d{1,5}\.\d{1,5}\.\d{1,5}$') {return $false}
    $v=$null
    [version]::TryParse($Build,[ref]$v)
}
function Get-SqlAuditFlag {
    param([object]$Item,[string]$Name)
    $v=Get-SqlAuditProperty $Item $Name
    if ($v -is [int] -or $v -is [long]) {if ($v -eq 0) {return 'No'};if ($v -eq 1) {return 'Yes'}}
    'Unknown'
}
function Assert-SqlAuditEndpoint {
    param([string]$Endpoint)
    if ($Endpoint -notmatch '^(?:tcp:)?[A-Za-z0-9][A-Za-z0-9_.-]{0,252}(?:\\[A-Za-z0-9_]{1,16}|,\d{1,5})?$') {throw 'Use an explicit SQL host, named instance or TCP host,port.'}
    if ($Endpoint -match ',(\d+)$') {if ([int]$Matches[1] -lt 1 -or [int]$Matches[1] -gt 65535) {throw 'Invalid TCP port.'}}
}
function New-SqlAuditConnectionString {
    param([string]$Endpoint,[int]$ConnectionTimeout,[bool]$MultiSubnetFailover)
    Assert-SqlAuditEndpoint $Endpoint
    $b=[Data.Common.DbConnectionStringBuilder]::new()
    $b.set_Item('Data Source',$Endpoint);$b.set_Item('Initial Catalog','master');$b.set_Item('Integrated Security','True');$b.set_Item('Encrypt','True')
    $b.set_Item('TrustServerCertificate','False');$b.set_Item('Connect Timeout',$ConnectionTimeout);$b.set_Item('Pooling','False')
    $b.set_Item('Application Name','SQLManiak.SQLServer.UpdateAudit');$b.set_Item('MultiSubnetFailover',$MultiSubnetFailover)
    $b.psbase.ConnectionString
}
function ConvertTo-SqlManiakSqlServerObservation {
    <#
    .SYNOPSIS
    Projects a supplied SERVERPROPERTY row without opening a connection.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$RequestedInstance,[Parameter(Mandatory)][psobject]$Row,
        [datetimeoffset]$ObservedUtc=[datetimeoffset]::UtcNow)
    Assert-SqlAuditEndpoint $RequestedInstance
    $server=Get-SqlAuditText $Row 'ServerName';$physical=Get-SqlAuditText $Row 'PhysicalNode';$build=Get-SqlAuditText $Row 'ProductVersion'
    $instance=Get-SqlAuditText $Row 'InstanceName'
    if ($null -ne $Row.PSObject.Properties['InstanceName'] -and $null -eq (Get-SqlAuditProperty $Row 'InstanceName')) {$instance='MSSQLSERVER'}
    $clustered=Get-SqlAuditFlag $Row 'IsClustered';$hadr=Get-SqlAuditFlag $Row 'IsHadrEnabled'
    $engineEdition=Get-SqlAuditProperty $Row 'EngineEdition'
    $validEdition=($engineEdition -is [int] -or $engineEdition -is [long]) -and $engineEdition -in 2,3,4
    $status=if ($server -and $physical -and $instance -and (Test-SqlAuditBuild $build) -and $validEdition -and $clustered -ne 'Unknown') {'Observed'} else {'Partial'}
    [pscustomobject][ordered]@{
        SchemaVersion=1;RequestedInstance=$RequestedInstance;ObservedUtc=$ObservedUtc.ToString('o');Status=$status
        Reason=$(if ($status -eq 'Observed') {'EnginePropertiesObserved'} else {'IncompleteOrUnsupportedEngineEvidence'})
        ServerName=$server;MachineName=(Get-SqlAuditText $Row 'MachineName');PhysicalNode=$physical;InstanceName=$instance
        ProductVersion=$build;ProductLevel=(Get-SqlAuditText $Row 'ProductLevel');ProductUpdateLevel=(Get-SqlAuditText $Row 'ProductUpdateLevel')
        ProductUpdateReference=(Get-SqlAuditText $Row 'ProductUpdateReference');ProductBuildType=(Get-SqlAuditText $Row 'ProductBuildType');Edition=(Get-SqlAuditText $Row 'Edition')
        EngineEdition=$engineEdition;IsClustered=$clustered;IsHadrEnabled=$hadr;AgStatus='NotRequested';AgRows=@();ComplianceStatus='NotAssessed'
    }
}
function New-SqlAuditError {
    param([string]$Endpoint)
    $r=ConvertTo-SqlManiakSqlServerObservation -RequestedInstance $Endpoint -Row ([pscustomobject]@{})
    $r.Status='Error';$r.Reason='EngineReadFailed';$r
}
function ConvertTo-SqlAuditAgEvidence {
    param([psobject]$Engine,[AllowEmptyCollection()][object[]]$Rows)
    $records=@(foreach ($row in $Rows) {
        if ((Get-SqlAuditText $row 'ServerName') -ine $Engine.ServerName -or (Get-SqlAuditText $row 'PhysicalNode') -ine $Engine.PhysicalNode) {throw 'Engine identity changed.'}
        [pscustomobject]@{GroupName=(Get-SqlAuditText $row 'GroupName');ReplicaServerName=(Get-SqlAuditText $row 'ReplicaServerName');LocalRole=(Get-SqlAuditText $row 'LocalRole');OperationalState=(Get-SqlAuditText $row 'OperationalState')}
    })
    $status=if ($records.Count -gt 0 -and @($records | Where-Object {-not $_.GroupName -or -not $_.ReplicaServerName -or -not $_.LocalRole}).Count -eq 0) {'LocalRowsObserved'} else {'Unknown'}
    [pscustomobject]@{Rows=$records;Status=$status}
}
function Get-SqlManiakSqlServerInventory {
    <#
    .SYNOPSIS
    Explicit read-only SQL inventory using integrated security and verified TLS.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$ServerInstance,[switch]$IncludeAvailabilityGroups,[switch]$MultiSubnetFailover,
        [ValidateRange(1,120)][int]$ConnectionTimeout=10,[ValidateRange(1,300)][int]$QueryTimeout=30)
    $connection=New-SqlAuditConnectionString -Endpoint $ServerInstance -ConnectionTimeout $ConnectionTimeout -MultiSubnetFailover ([bool]$MultiSubnetFailover)
    try {
        Import-Module SqlServer -MinimumVersion 22.0 -ErrorAction Stop
        $rows=@(SqlServer\Invoke-Sqlcmd -ConnectionString $connection -Query $script:SqlAuditEngineQuery -QueryTimeout $QueryTimeout -AbortOnError -DisableCommands -DisableVariables -ErrorAction Stop)
        if ($rows.Count -ne 1) {throw 'Expected one engine property row.'}
        $r=ConvertTo-SqlManiakSqlServerObservation -RequestedInstance $ServerInstance -Row $rows[0]
    } catch {return (New-SqlAuditError -Endpoint $ServerInstance)}
    if ($IncludeAvailabilityGroups) {
        if ($r.Status -ne 'Observed' -or $r.IsHadrEnabled -eq 'Unknown') {$r.AgStatus='Unknown'}
        elseif ($r.IsHadrEnabled -eq 'No') {$r.AgStatus='NotEnabledObserved'}
        else {
            try {
                $ag=@(SqlServer\Invoke-Sqlcmd -ConnectionString $connection -Query $script:SqlAuditAgQuery -QueryTimeout $QueryTimeout -AbortOnError -DisableCommands -DisableVariables -ErrorAction Stop)
                $evidence=ConvertTo-SqlAuditAgEvidence -Engine $r -Rows $ag
                $r.AgRows=$evidence.Rows
                $r.AgStatus=$evidence.Status
            } catch {$r.AgStatus='Error';$r.AgRows=@()}
        }
    }
    $r
}
function Get-SqlManiakSqlServerBatch {
    [CmdletBinding()]
    param([Parameter(Mandatory)][ValidateCount(1,64)][string[]]$ServerInstance,[switch]$IncludeAvailabilityGroups,[switch]$MultiSubnetFailover,
        [ValidateRange(1,120)][int]$ConnectionTimeout=10,[ValidateRange(1,300)][int]$QueryTimeout=30)
    $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($endpoint in $ServerInstance) {
        Assert-SqlAuditEndpoint $endpoint
        if (-not $seen.Add($endpoint)) {throw 'Duplicate SQL target.'}
    }
    foreach ($endpoint in $ServerInstance) {
        Get-SqlManiakSqlServerInventory -ServerInstance $endpoint -IncludeAvailabilityGroups:$IncludeAvailabilityGroups -MultiSubnetFailover:$MultiSubnetFailover -ConnectionTimeout $ConnectionTimeout -QueryTimeout $QueryTimeout
    }
}
function Get-SqlManiakSqlServerComponent {
    <#
    .SYNOPSIS
    Explicit local 64-bit registry observation on a physical Windows node.
    .DESCRIPTION
    SQL and OLAP instance mappings and Setup PatchLevel/Version/Edition only.
    Does not start SQL services, read remote registry or infer running build.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][switch]$Local)
    if (-not $Local -or -not $IsWindows -or -not [Environment]::Is64BitOperatingSystem) {throw 'Explicit local Windows 64-bit collection required.'}
    $root=$null
    $sources=@(foreach ($kind in 'SQL','OLAP') {
        $status='Error';$records=@();$mapping=$null
        try {
            $root=[Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine,[Microsoft.Win32.RegistryView]::Registry64)
            $mapping=$root.OpenSubKey("SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names\$kind",$false)
            if ($null -eq $mapping) {$status='Unknown'}
            else {
                $records=@(foreach ($name in $mapping.GetValueNames()) {
                    $id=$mapping.GetValue($name,$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
                    $setup=$null;$patch=$null;$version=$null;$edition=$null;$itemStatus='Unknown'
                    try {
                        if ($id -is [string] -and $id -match '^[A-Za-z0-9_.-]{1,128}$') {
                            $setup=$root.OpenSubKey("SOFTWARE\Microsoft\Microsoft SQL Server\$id\Setup",$false)
                            if ($null -ne $setup) {
                                $patch=$setup.GetValue('PatchLevel',$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
                                $version=$setup.GetValue('Version',$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
                                $edition=$setup.GetValue('Edition',$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
                                if (Test-SqlAuditBuild $patch) {$itemStatus='Observed'}
                            }
                        }
                    } catch {$itemStatus='Error'} finally {if ($null -ne $setup) {$setup.Dispose()}}
                    [pscustomobject]@{Component=$kind;InstanceName=$name;InstanceId=$(if ($id -is [string]) {$id} else {$null});RegistryPatchLevel=$(if ($patch -is [string]) {$patch} else {$null});RegistryVersion=$(if ($version -is [string]) {$version} else {$null});Edition=$(if ($edition -is [string]) {$edition} else {$null});Status=$itemStatus}
                })
                $status=if (@($records | Where-Object Status -ne Observed).Count -gt 0) {'Partial'} else {'Observed'}
            }
        } catch {$status='Error';$records=@()} finally {if ($null -ne $mapping) {$mapping.Dispose()};if ($null -ne $root) {$root.Dispose();$root=$null}}
        [pscustomobject]@{Source=$kind;Status=$status;Records=$records}
    })
    [pscustomobject]@{SchemaVersion=1;ComputerName=[Environment]::MachineName;ObservedUtc=[datetimeoffset]::UtcNow.ToString('o');Sources=$sources;EvidenceKind='LocalRegistry';ComplianceStatus='NotAssessed'}
}
