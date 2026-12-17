$script:IdentityColumns="CONVERT(nvarchar(128),SERVERPROPERTY('ServerName')) AS ServerName, CONVERT(nvarchar(128),SERVERPROPERTY('ComputerNamePhysicalNetBIOS')) AS PhysicalNode, COALESCE(CONVERT(nvarchar(128),SERVERPROPERTY('InstanceName')),N'MSSQLSERVER') AS InstanceName, CONVERT(nvarchar(128),SERVERPROPERTY('ProductVersion')) AS Build"
$script:IdentityQuery="SELECT $script:IdentityColumns, DB_NAME() AS DatabaseName"
$script:CaQueries=[ordered]@{
 ServerConfiguration="SELECT TOP(10001) $script:IdentityColumns,N'Instance' AS [Scope],name AS [Key],CONVERT(nvarchar(128),value) AS Configured,CONVERT(nvarchar(128),value_in_use) AS Effective FROM sys.configurations"
 Databases=@"
SELECT TOP(10001) $script:IdentityColumns,d.name AS [Scope],v.[Key],NULL AS Configured,v.Effective
FROM sys.databases AS d CROSS APPLY (VALUES
(N'CompatibilityLevel',CONVERT(nvarchar(128),d.compatibility_level)),
(N'RecoveryModel',CONVERT(nvarchar(128),d.recovery_model_desc)),
(N'PageVerify',CONVERT(nvarchar(128),d.page_verify_option_desc)),
(N'AutoCreateStats',CONVERT(nvarchar(128),d.is_auto_create_stats_on)),
(N'AutoUpdateStats',CONVERT(nvarchar(128),d.is_auto_update_stats_on)),
(N'AutoUpdateStatsAsync',CONVERT(nvarchar(128),d.is_auto_update_stats_async_on)),
(N'ReadCommittedSnapshot',CONVERT(nvarchar(128),d.is_read_committed_snapshot_on)),
(N'SnapshotIsolation',CONVERT(nvarchar(128),d.snapshot_isolation_state_desc)),
(N'AutoClose',CONVERT(nvarchar(128),d.is_auto_close_on)),
(N'AutoShrink',CONVERT(nvarchar(128),d.is_auto_shrink_on)),
(N'Trustworthy',CONVERT(nvarchar(128),d.is_trustworthy_on)),
(N'QueryStoreOn',CONVERT(nvarchar(128),d.is_query_store_on))) AS v([Key],Effective)
"@
 TempDB=@"
SELECT TOP(10001) $script:IdentityColumns,m.name AS [Scope],v.[Key],v.Configured,v.Effective
FROM sys.master_files AS m LEFT JOIN tempdb.sys.database_files AS f ON f.file_id=m.file_id
CROSS APPLY (VALUES
(N'FileType',CONVERT(nvarchar(2048),m.type_desc),CONVERT(nvarchar(2048),f.type_desc)),
(N'Path',CONVERT(nvarchar(2048),m.physical_name),CONVERT(nvarchar(2048),f.physical_name)),
(N'SizePages8KB',CONVERT(nvarchar(2048),m.size),CONVERT(nvarchar(2048),f.size)),
(N'Growth',CONCAT(m.growth,N' / percent=',m.is_percent_growth),CASE WHEN f.file_id IS NOT NULL THEN CONCAT(f.growth,N' / percent=',f.is_percent_growth) END),
(N'MaxSizePages8KB',CONVERT(nvarchar(2048),m.max_size),CONVERT(nvarchar(2048),f.max_size))) AS v([Key],Configured,Effective)
WHERE m.database_id=2
"@
 QueryStore=@"
SELECT $script:IdentityColumns,DB_NAME() AS [Scope],v.[Key],v.Configured,v.Effective
FROM sys.database_query_store_options AS q CROSS APPLY (VALUES
(N'OperationMode',CONVERT(nvarchar(128),q.desired_state_desc),CONVERT(nvarchar(128),q.actual_state_desc)),
(N'CaptureMode',CONVERT(nvarchar(128),q.query_capture_mode_desc),NULL),
(N'MaxStorageMB',CONVERT(nvarchar(128),q.max_storage_size_mb),NULL),
(N'StaleThresholdDays',CONVERT(nvarchar(128),q.stale_query_threshold_days),NULL),
(N'IntervalMinutes',CONVERT(nvarchar(128),q.interval_length_minutes),NULL),
(N'SizeCleanupMode',CONVERT(nvarchar(128),q.size_based_cleanup_mode_desc),NULL),
(N'ReadonlyReason',NULL,CONVERT(nvarchar(128),q.readonly_reason))) AS v([Key],Configured,Effective)
"@
 Listener="SELECT TOP(10001) $script:IdentityColumns,CONCAT(ip_address,N':',port,N' / ',type_desc) AS [Scope],N'ListenerState' AS [Key],NULL AS Configured,CONVERT(nvarchar(128),state_desc) AS Effective FROM sys.dm_tcp_listener_states"
 Connection="SELECT $script:IdentityColumns,N'CurrentConnection' AS [Scope],v.[Key],NULL AS Configured,v.Effective FROM sys.dm_exec_connections AS c CROSS APPLY (VALUES(N'Transport',CONVERT(nvarchar(128),c.net_transport)),(N'Authentication',CONVERT(nvarchar(128),c.auth_scheme)),(N'Encryption',CONVERT(nvarchar(128),c.encrypt_option))) AS v([Key],Effective) WHERE c.session_id=@@SPID AND c.parent_connection_id IS NULL"
 NetworkRegistry="SELECT TOP(10001) $script:IdentityColumns,registry_key AS [Scope],value_name AS [Key],CONVERT(nvarchar(2048),value_data) AS Configured,NULL AS Effective FROM sys.dm_server_registry WHERE registry_key LIKE N'%SuperSocketNetLib' AND value_name IN(N'ForceEncryption',N'ForceStrictEncryption',N'Certificate')"
 Services="SELECT TOP(10001) $script:IdentityColumns,servicename AS [Scope],v.[Key],v.Configured,v.Effective FROM sys.dm_server_services CROSS APPLY (VALUES(N'ServiceAccount',CONVERT(nvarchar(256),service_account),NULL),(N'StartupType',CONVERT(nvarchar(256),startup_type_desc),NULL),(N'Status',NULL,CONVERT(nvarchar(256),status_desc))) AS v([Key],Configured,Effective)"
}
$script:TraceQuery='DBCC TRACESTATUS (-1) WITH NO_INFOMSGS;'
function New-CaConnection {
 param([string]$Endpoint,[string]$Database='master',[int]$Timeout,[bool]$MultiSubnet)
 Assert-CaEndpoint $Endpoint;Assert-CaText $Database 128
 $b=[Data.Common.DbConnectionStringBuilder]::new()
 $b.set_Item('Data Source',$Endpoint);$b.set_Item('Initial Catalog',$Database);$b.set_Item('Integrated Security','True');$b.set_Item('Encrypt','True');$b.set_Item('TrustServerCertificate','False');$b.set_Item('Connect Timeout',$Timeout);$b.set_Item('Pooling','False');$b.set_Item('MultiSubnetFailover',$MultiSubnet);$b.set_Item('Application Name','SQLManiak.SQLServer.ConfigurationAudit')
 $b.psbase.ConnectionString
}
function Test-CaIdentity($Row,$Identity){
 $Row.ServerName -ceq $Identity.ServerName -and $Row.PhysicalNode -ceq $Identity.PhysicalNode -and $Row.InstanceName -ceq $Identity.InstanceName -and $Row.Build -ceq $Identity.Build
}
function Convert-CaValue($v){if($null -eq $v -or $v -is [DBNull] -or $v -eq ''){return $null};if($v -isnot [string]){throw 'Unexpected projection type.'};Assert-CaText $v 2048;$v}
function ConvertFrom-CaRows {
 param([string]$Source,[AllowEmptyCollection()][object[]]$Rows,$Identity)
 if(-not $Rows.Count){return (New-CaSource -Name $Source -Status Unknown -Reason NoVisibleRows)}
 if($Rows.Count -gt 10000){return (New-CaSource -Name $Source -Status Unknown -Reason RowLimitExceeded)}
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal);$missing=$false
 $items=@(foreach($r in $Rows){
  if(-not (Test-CaIdentity $r $Identity)){throw 'Identity drift.'}
  Assert-CaText $r.Scope;Assert-CaText $r.Key
  if(-not $seen.Add((Get-CaRowKey $r))){throw 'Duplicate exact key.'}
  $c=Convert-CaValue $r.Configured;$e=Convert-CaValue $r.Effective
  if($null -eq $c -and $null -eq $e){$missing=$true;continue}
  [pscustomobject]@{Scope=$r.Scope;Key=$r.Key;Configured=$c;Effective=$e}
 })
 New-CaSource -Name $Source -Status $(if($missing){'Partial'}else{'Observed'}) -Rows $items -Reason VisibleRowsOnly
}
function ConvertFrom-CaTraceRows {
 param([AllowEmptyCollection()][object[]]$Rows)
 if($Rows.Count -eq 0 -or $Rows.Count -gt 10000){return (New-CaSource -Name TraceFlags -Status Unknown -Reason NoVisibleRowsOrLimit)}
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
 $items=@(foreach($r in $Rows){
  if($r.TraceFlag -isnot [int] -or $r.TraceFlag -lt 1 -or $r.Status -notin 0,1 -or $r.Global -notin 0,1){throw 'Invalid trace flag row.'}
  if($r.Global -ne 1){continue}
  $key=[string]$r.TraceFlag;if(-not $seen.Add($key)){throw 'Duplicate global trace flag.'}
  [pscustomobject]@{Scope='Global';Key=$key;Configured=$null;Effective=[string]$r.Status}
 })
 if(-not $items.Count){return (New-CaSource -Name TraceFlags -Status Unknown -Reason NoVisibleGlobalRows)}
 New-CaSource -Name TraceFlags -Status Observed -Rows $items -Reason GlobalVisibleRowsOnly
}
function Get-SqlManiakSqlConfigurationInventory {
 [CmdletBinding()]
 param([Parameter(Mandatory)][ValidateCount(1,64)][string[]]$ServerInstance,
 [ValidateSet('ServerConfiguration','Databases','TempDB','QueryStore','TraceFlags','Listener','Connection','NetworkRegistry','Services')][string[]]$Include=@('ServerConfiguration','Databases','TempDB'),
 [ValidateCount(1,128)][string[]]$QueryStoreDatabase,[ValidateRange(1,120)][int]$ConnectionTimeout=10,[ValidateRange(1,300)][int]$QueryTimeout=30,[switch]$MultiSubnetFailover)
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach($target in $ServerInstance){Assert-CaEndpoint $target;if(-not $seen.Add($target)){throw 'Duplicate endpoint.'}}
 if('QueryStore' -in $Include -and -not $QueryStoreDatabase){throw 'QueryStore requires explicit database scope.'}
 if($QueryStoreDatabase -and 'QueryStore' -notin $Include){throw 'QueryStore scope requires Include QueryStore.'}
 $dbs=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
 foreach($db in $QueryStoreDatabase){Assert-CaText $db 128;if(-not $dbs.Add($db)){throw 'Duplicate database scope.'}}
 $provider=$false;try{Import-Module SqlServer -MinimumVersion 22.0 -ErrorAction Stop;$provider=$true}catch{}
 foreach($target in $ServerInstance){
  $start=[datetimeoffset]::UtcNow;$identity=$null;$sources=@()
  $connection=New-CaConnection -Endpoint $target -Timeout $ConnectionTimeout -MultiSubnet ([bool]$MultiSubnetFailover)
  try {
   if(-not $provider){throw 'Provider unavailable.'}
   $opts=@{ConnectionString=$connection;QueryTimeout=$QueryTimeout;AbortOnError=$true;DisableCommands=$true;DisableVariables=$true;ErrorAction='Stop'}
   $ids=@(SqlServer\Invoke-Sqlcmd @opts -Query $script:IdentityQuery)
   if($ids.Count -ne 1){throw 'Identity missing.'};$identity=$ids[0]
   foreach($v in @($identity.ServerName,$identity.PhysicalNode,$identity.InstanceName,$identity.Build)){Assert-CaText $v}
   foreach($name in @($Include|Sort-Object -Unique)){
    try{
     if($name -eq 'TraceFlags'){
      $pre=@(SqlServer\Invoke-Sqlcmd @opts -Query $script:IdentityQuery)
      $data=@(SqlServer\Invoke-Sqlcmd @opts -Query $script:TraceQuery)
      $post=@(SqlServer\Invoke-Sqlcmd @opts -Query $script:IdentityQuery)
      if($pre.Count -ne 1 -or $post.Count -ne 1 -or -not (Test-CaIdentity $pre[0] $identity) -or -not (Test-CaIdentity $post[0] $identity)){throw 'Trace identity drift.'}
      $sources+=ConvertFrom-CaTraceRows -Rows $data
     }elseif($name -eq 'QueryStore'){
      $all=@();$partial=$false
      foreach($db in $QueryStoreDatabase){
       try{
        $dbopts=$opts.Clone();$dbopts.ConnectionString=New-CaConnection -Endpoint $target -Database $db -Timeout $ConnectionTimeout -MultiSubnet ([bool]$MultiSubnetFailover)
        $data=@(SqlServer\Invoke-Sqlcmd @dbopts -Query $script:CaQueries.QueryStore)
        if(@($data|Where-Object Scope -CNE $db).Count){throw 'Database identity mismatch.'}
        $s=ConvertFrom-CaRows -Source QueryStore -Rows $data -Identity $identity
        if($s.Status -ne 'Observed'){$partial=$true};$all+=@($s.Rows)
       }catch{$partial=$true}
      }
      if($all.Count -gt 10000){$sources+=New-CaSource -Name QueryStore -Status Unknown -Reason RowLimitExceeded}
      else{$sources+=New-CaSource -Name QueryStore -Status $(if($partial){'Partial'}else{'Observed'}) -Rows $all -Reason ExplicitDatabaseScopeOnly}
     }else{
      $data=@(SqlServer\Invoke-Sqlcmd @opts -Query $script:CaQueries[$name])
      $sources+=ConvertFrom-CaRows -Source $name -Rows $data -Identity $identity
     }
    }catch{$sources+=New-CaSource -Name $name -Status Error -Reason ReadFailedOrIdentityDrift}
   }
   $end=@(SqlServer\Invoke-Sqlcmd @opts -Query $script:IdentityQuery)
   if($end.Count -ne 1 -or -not (Test-CaIdentity $end[0] $identity)){throw 'Identity drift.'}
  }catch{$identity=$null;$sources=@(foreach($name in @($Include|Sort-Object -Unique)){New-CaSource -Name $name -Status Error -Reason ProviderOrIdentityUnavailable})}
  $p=@{Target=$target;Sources=$sources;StartedUtc=$start;CompletedUtc=[datetimeoffset]::UtcNow}
  if($null -ne $identity){$p.ServerName=$identity.ServerName;$p.PhysicalNode=$identity.PhysicalNode;$p.InstanceName=$identity.InstanceName;$p.Build=$identity.Build}
  New-SqlManiakSqlConfigurationObservation @p
 }
}
