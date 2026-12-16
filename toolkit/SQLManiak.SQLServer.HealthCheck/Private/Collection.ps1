# Fixed SELECT queries only. Every populated result carries physical/logical identity.
$script:IdentityColumns="CONVERT(nvarchar(128),SERVERPROPERTY('ServerName')) AS ServerName, CONVERT(nvarchar(128),SERVERPROPERTY('ComputerNamePhysicalNetBIOS')) AS PhysicalNode, COALESCE(CONVERT(nvarchar(128),SERVERPROPERTY('InstanceName')),N'MSSQLSERVER') AS InstanceName"
$script:IdentityQuery="SELECT $script:IdentityColumns, CONVERT(nvarchar(128),SERVERPROPERTY('ProductVersion')) AS Build"
# Query projections are bounded by TOP 10001, with overflow rejected; no arbitrary input interpolated.
$script:HcQueries=[ordered]@{
 Engine="SELECT $script:IdentityColumns, N'Build' AS [Key], CONVERT(nvarchar(128),SERVERPROPERTY('ProductVersion')) AS [Value], N'Info' AS Signal UNION ALL SELECT $script:IdentityColumns,N'StartTimeLocal',CONVERT(nvarchar(40),sqlserver_start_time,126),N'Info' FROM sys.dm_os_sys_info"
 Connectivity="SELECT $script:IdentityColumns,N'CurrentConnection' AS [Key], CONCAT(net_transport,N' / ',auth_scheme,N' / encrypted=',encrypt_option) AS [Value], CASE WHEN auth_scheme=N'KERBEROS' AND encrypt_option=N'TRUE' THEN N'OK' ELSE N'Warning' END AS Signal FROM sys.dm_exec_connections WHERE session_id=@@SPID AND parent_connection_id IS NULL"
 Databases="SELECT TOP (10001) $script:IdentityColumns, name AS [Key], CONCAT(state_desc,N' / ',recovery_model_desc,N' / read_only=',is_read_only) AS [Value], CASE WHEN state_desc=N'ONLINE' THEN N'OK' WHEN state_desc IN(N'SUSPECT',N'RECOVERY_PENDING',N'EMERGENCY') THEN N'Problem' ELSE N'Warning' END AS Signal FROM sys.databases"
 Services="SELECT TOP (10001) $script:IdentityColumns, servicename AS [Key], CONCAT(status_desc,N' / ',startup_type_desc) AS [Value], CASE WHEN status_desc=N'Running' THEN N'OK' WHEN status_desc=N'Stopped' THEN N'Warning' ELSE N'Unknown' END AS Signal FROM sys.dm_server_services"
 Jobs=@"
SELECT TOP (10001) $script:IdentityColumns,CONVERT(nvarchar(36),j.job_id) AS [Key],
 CONCAT(j.name,N' / enabled=',j.enabled,N' / last outcome=',COALESCE(CONVERT(nvarchar(12),h.run_status),N'unknown')) AS [Value],
 CASE WHEN j.enabled=0 THEN N'Info' WHEN h.run_status=0 THEN N'Problem' WHEN h.run_status=1 THEN N'OK' WHEN h.run_status IN(2,3,4) THEN N'Warning' ELSE N'Unknown' END AS Signal
FROM msdb.dbo.sysjobs AS j OUTER APPLY (SELECT TOP(1) run_status FROM msdb.dbo.sysjobhistory WHERE job_id=j.job_id AND step_id=0 ORDER BY instance_id DESC) AS h
"@
 Backups=@"
SELECT TOP (10001) $script:IdentityColumns,CONCAT(d.name,N' / ',t.Kind) AS [Key],
 COALESCE(CONVERT(nvarchar(40),b.LastFinish,126),N'No visible history') AS [Value],
 CASE WHEN b.LastFinish IS NULL THEN N'Unknown' ELSE N'Info' END AS Signal
FROM sys.databases AS d CROSS JOIN (VALUES(N'D'),(N'I'),(N'L')) AS t(Kind)
OUTER APPLY (SELECT MAX(backup_finish_date) AS LastFinish FROM msdb.dbo.backupset WHERE database_name=d.name AND type=t.Kind AND is_copy_only=0 AND database_guid IS NOT NULL AND database_guid=(SELECT database_guid FROM sys.database_recovery_status WHERE database_id=d.database_id)) AS b
WHERE d.database_id<>2 AND (t.Kind<>N'L' OR d.recovery_model_desc<>N'SIMPLE')
"@
 Storage=@"
SELECT TOP (10001) $script:IdentityColumns,CONCAT(f.database_id,N':',f.file_id) AS [Key],
 CONCAT(COALESCE(v.volume_mount_point,N'unknown'),N' / total=',v.total_bytes,N' / free=',v.available_bytes) AS [Value],
 CASE WHEN v.total_bytes IS NULL OR v.total_bytes<=0 OR v.available_bytes IS NULL OR v.available_bytes<0 OR v.available_bytes>v.total_bytes THEN N'Unknown' WHEN CONVERT(float,v.available_bytes)/NULLIF(v.total_bytes,0)<0.10 THEN N'Warning' ELSE N'OK' END AS Signal
FROM sys.master_files AS f OUTER APPLY sys.dm_os_volume_stats(f.database_id,f.file_id) AS v
"@
 AG=@"
SELECT TOP (10001) $script:IdentityColumns, CONCAT(g.name,N' / ',r.replica_server_name,N' / ',CONVERT(nvarchar(128),d.name)) AS [Key],
 CONCAT(a.role_desc,N' / ',s.synchronization_state_desc,N' / ',s.synchronization_health_desc,N' / suspended=',s.is_suspended) AS [Value],
 CASE WHEN s.is_suspended=1 OR s.synchronization_health_desc=N'NOT_HEALTHY' THEN N'Problem' WHEN s.synchronization_health_desc=N'HEALTHY' AND a.role_desc IN(N'PRIMARY',N'SECONDARY') THEN N'OK' WHEN s.synchronization_health_desc=N'PARTIALLY_HEALTHY' THEN N'Warning' ELSE N'Unknown' END AS Signal
FROM sys.dm_hadr_database_replica_states AS s
JOIN sys.availability_groups AS g ON s.group_id=g.group_id
JOIN sys.availability_replicas AS r ON s.replica_id=r.replica_id
JOIN sys.dm_hadr_availability_replica_states AS a ON a.replica_id=s.replica_id AND a.is_local=1
JOIN sys.databases AS d ON d.database_id=s.database_id WHERE s.is_local=1
"@
 Configuration="SELECT TOP (10001) $script:IdentityColumns,name AS [Key],CONCAT(CONVERT(nvarchar(128),value),N' / in_use=',CONVERT(nvarchar(128),value_in_use)) AS [Value],N'Info' AS Signal FROM sys.configurations"
}
function New-HcConnection {
 param([string]$Endpoint,[int]$Timeout,[bool]$MultiSubnet)
 Assert-HcEndpoint $Endpoint
 $b=[Data.Common.DbConnectionStringBuilder]::new()
 $b.set_Item('Data Source',$Endpoint);$b.set_Item('Initial Catalog','master')
 $b.set_Item('Integrated Security','True');$b.set_Item('Encrypt','True');$b.set_Item('TrustServerCertificate','False')
 $b.set_Item('Connect Timeout',$Timeout);$b.set_Item('Pooling','False');$b.set_Item('MultiSubnetFailover',$MultiSubnet)
 $b.set_Item('Application Name','SQLManiak.SQLServer.HealthCheck')
 $b.psbase.ConnectionString
}
function ConvertFrom-HcRows {
 param([string]$Section,[AllowEmptyCollection()][object[]]$Rows,$Identity)
 if($Rows.Count -eq 0){return (New-HcSection -Name $Section -Status Unknown -Reason 'NoVisibleRows')}
 if($Rows.Count -gt 10000){return (New-HcSection -Name $Section -Status Unknown -Reason 'RowLimitExceeded')}
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 $records=@(foreach($r in $Rows){
  if($r.ServerName -ine $Identity.ServerName -or $r.PhysicalNode -ine $Identity.PhysicalNode -or $r.InstanceName -ine $Identity.InstanceName){throw 'Identity drift.'}
  Assert-HcText $r.Key;Assert-HcText $r.Value 2048
  if(-not $seen.Add($r.Key) -or $r.Signal -notin 'OK','Problem','Warning','Info','Unknown'){throw 'Invalid row.'}
  [pscustomobject]@{Key=$r.Key;Value=$r.Value;Signal=$r.Signal}
 })
 New-HcSection -Name $Section -Status Observed -Rows $records -Reason 'VisibleRowsOnly'
}
function Get-SqlManiakSqlHealthInventory {
 [CmdletBinding()]
 param([Parameter(Mandatory)][ValidateCount(1,64)][string[]]$ServerInstance,[Parameter(Mandatory)][string]$RunId,
 [Parameter(Mandatory)][ValidateSet('Before','After')][string]$Stage,
 [ValidateSet('Engine','Connectivity','Databases','Services','Jobs','Backups','Storage','AG','Configuration')][string[]]$Include=@('Engine','Connectivity','Databases'),
 [ValidateRange(1,120)][int]$ConnectionTimeout=10,[ValidateRange(1,300)][int]$QueryTimeout=30,[switch]$MultiSubnetFailover)
 Assert-HcText $RunId 128
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach($target in $ServerInstance){Assert-HcEndpoint $target;if(-not $seen.Add($target)){throw 'Duplicate endpoint.'}}
 $provider=$false
 try{Import-Module SqlServer -MinimumVersion 22.0 -ErrorAction Stop;$provider=$true}catch{}
 foreach($target in $ServerInstance){
  $start=[datetimeoffset]::UtcNow;$identity=$null;$sections=@()
  $connection=New-HcConnection -Endpoint $target -Timeout $ConnectionTimeout -MultiSubnet ([bool]$MultiSubnetFailover)
  try {
   if(-not $provider){throw 'Provider unavailable.'}
   $opts=@{ConnectionString=$connection;QueryTimeout=$QueryTimeout;AbortOnError=$true;DisableCommands=$true;DisableVariables=$true;ErrorAction='Stop'}
   $ids=@(SqlServer\Invoke-Sqlcmd @opts -Query $script:IdentityQuery)
   if($ids.Count -ne 1){throw 'Identity missing.'};$identity=$ids[0]
   Assert-HcText $identity.ServerName;Assert-HcText $identity.PhysicalNode;Assert-HcText $identity.InstanceName;Assert-HcText $identity.Build
   foreach($name in @($Include|Sort-Object -Unique)){
    try{$data=@(SqlServer\Invoke-Sqlcmd @opts -Query $script:HcQueries[$name]);$sections+=ConvertFrom-HcRows -Section $name -Rows $data -Identity $identity}
    catch{$sections+=New-HcSection -Name $name -Status Error -Reason 'ReadFailedOrIdentityDrift'}
   }
   $final=@(SqlServer\Invoke-Sqlcmd @opts -Query $script:IdentityQuery)
   if($final.Count -ne 1 -or $final[0].ServerName -ine $identity.ServerName -or $final[0].PhysicalNode -ine $identity.PhysicalNode -or $final[0].InstanceName -ine $identity.InstanceName -or $final[0].Build -cne $identity.Build){throw 'Identity or build changed.'}
  } catch {
   $identity=$null;$sections=@(foreach($name in @($Include|Sort-Object -Unique)){New-HcSection -Name $name -Status Error -Reason 'ProviderOrIdentityUnavailable'})
  }
  $params=@{Target=$target;RunId=$RunId;Stage=$Stage;Sections=$sections;StartedUtc=$start;CompletedUtc=[datetimeoffset]::UtcNow}
  if($null -ne $identity){$params.ServerName=$identity.ServerName;$params.PhysicalNode=$identity.PhysicalNode;$params.InstanceName=$identity.InstanceName}
  New-SqlManiakSqlHealthObservation @params
 }
}
