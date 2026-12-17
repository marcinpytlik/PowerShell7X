#Requires -Version 7.4
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$root=Split-Path $PSScriptRoot -Parent
$loaded=@(Get-Module SqlServer).Count
$m=Import-Module (Join-Path $root 'SQLManiak.SQLServer.ConfigurationAudit.psd1') -Force -PassThru
function Assert([bool]$Ok,[string]$Label){if(-not $Ok){throw "FAILED: $Label"}}
function Reject([scriptblock]$Action,[string]$Label){$caught=$false;try{& $Action|Out-Null}catch{$caught=$true};Assert $caught $Label}
Assert (@(Get-Command -Module SQLManiak.SQLServer.ConfigurationAudit).Count -eq 7) 'exports'
Assert (@(Get-Module SqlServer).Count -eq $loaded) 'inert import'
Reject {Get-SqlManiakSqlConfigurationInventory -ServerInstance 'host;Encrypt=False'} 'injection'
Reject {Get-SqlManiakSqlConfigurationInventory -ServerInstance @('host','HOST')} 'duplicate'
Reject {Get-SqlManiakSqlConfigurationInventory -ServerInstance 'host,65536'} 'port'
Reject {Get-SqlManiakSqlConfigurationInventory -ServerInstance 'host' -Include QueryStore} 'explicit Query Store scope'
$c=& $m {New-CaConnection -Endpoint 'tcp:LAB,1433' -Database 'A;Encrypt=False' -Timeout 10 -MultiSubnet $true}
$b=[Data.Common.DbConnectionStringBuilder]::new();$b.psbase.ConnectionString=$c
Assert ($b.get_Item('Encrypt') -eq 'True' -and $b.get_Item('TrustServerCertificate') -eq 'False' -and $b.get_Item('Integrated Security') -eq 'True' -and $b.get_Item('Initial Catalog') -eq 'A;Encrypt=False' -and -not $b.ContainsKey('Password')) 'TLS and database escaping'
$id=[pscustomobject]@{ServerName='FCI-LAB';PhysicalNode='NODE1';InstanceName='MSSQLSERVER';Build='16.0.9000.1'}
$r=[pscustomobject]@{ServerName='FCI-LAB';PhysicalNode='NODE1';InstanceName='MSSQLSERVER';Build='16.0.9000.1';Scope='Instance';Key='max degree of parallelism';Configured='8';Effective='4'}
$project=& $m {param($r,$i) ConvertFrom-CaRows -Source ServerConfiguration -Rows @($r) -Identity $i} $r $id
Assert ($project.Status -eq 'Observed' -and $project.Rows[0].Configured -eq '8' -and $project.Rows[0].Effective -eq '4') 'two fields'
$r.PhysicalNode='NODE2'
Reject {& $m {param($r,$i) ConvertFrom-CaRows -Source ServerConfiguration -Rows @($r) -Identity $i} $r $id} 'identity mismatch'
$tf=& $m {ConvertFrom-CaTraceRows -Rows @([pscustomobject]@{TraceFlag=3226;Status=1;Global=1;Session=0},[pscustomobject]@{TraceFlag=4199;Status=1;Global=0;Session=1})}
Assert ($tf.Rows.Count -eq 1 -and $tf.Rows[0].Key -eq '3226') 'global trace scope'
$empty=& $m {ConvertFrom-CaTraceRows -Rows @()}
Assert ($empty.Status -eq 'Unknown') 'empty trace not absence proof'
Write-Output 'CA-01/02: PASS (inert import, explicit scope, TLS, projections, trace isolation)'
$now=[datetimeoffset]'2026-02-01T12:00:00Z'
function Src([string]$Name,[string]$Key,[string]$C,[string]$E,[string]$Status='Observed',[string]$Scope='Instance'){
 [pscustomobject]@{Name=$Name;Status=$Status;Reason='Synthetic';Rows=@([pscustomobject]@{Scope=$Scope;Key=$Key;Configured=$(if($C){$C}else{$null});Effective=$(if($E){$E}else{$null})})}
}
function Obs([object[]]$Sources,[string]$Node='NODE1',[string]$Target='FCI-LAB',[int]$Minutes=-10){
 $time=$now.AddMinutes($Minutes)
 New-SqlManiakSqlConfigurationObservation -Target $Target -ServerName $Target -PhysicalNode $Node -InstanceName 'MSSQLSERVER' -Build '16.0.9000.1' -Sources $Sources -StartedUtc $time -CompletedUtc $time.AddMinutes(1)
}
$before=Obs @((Src ServerConfiguration 'max degree of parallelism' '8' '4'),(Src TempDB Growth '64' '64')) NODE1 FCI-LAB -20
$after=Obs @((Src ServerConfiguration 'max degree of parallelism' '8' '8'),(Src TempDB Growth '64' '128')) NODE2 FCI-LAB -2
$baseline=[pscustomobject]@{SchemaVersion=1;BaselineId='SYNTHETIC';ApprovedBy='Operator';ValidFromUtc='2026-01-01T00:00:00Z';ValidUntilUtc='2026-03-01T00:00:00Z';Rules=@(
 [pscustomobject]@{Target='FCI-LAB';ServerName='FCI-LAB';InstanceName='MSSQLSERVER';Source='ServerConfiguration';Scope='Instance';Key='max degree of parallelism';Field='Configured';AllowedValues=@('8')},
 [pscustomobject]@{Target='FCI-LAB';ServerName='FCI-LAB';InstanceName='MSSQLSERVER';Source='ServerConfiguration';Scope='Instance';Key='max degree of parallelism';Field='Effective';AllowedValues=@('8')},
 [pscustomobject]@{Target='FCI-LAB';ServerName='FCI-LAB';InstanceName='MSSQLSERVER';PhysicalNode='NODE1';Source='TempDB';Scope='Instance';Key='Growth';Field='Effective';AllowedValues=@('64')})}
$a=@(Test-SqlManiakSqlConfigurationCompliance -Inventory @($before) -Baseline $baseline -AsOfUtc $now)
Assert ($a[0].ComplianceStatus -eq 'Compliant' -and $a[1].ComplianceStatus -eq 'NonCompliant' -and $a[2].ComplianceStatus -eq 'Compliant') 'separate fields'
$a=@(Test-SqlManiakSqlConfigurationCompliance -Inventory @($after) -Baseline $baseline -AsOfUtc $now)
Assert ($a[1].ComplianceStatus -eq 'Compliant' -and $a[2].ComplianceStatus -eq 'Unknown') 'physical baseline'
Assert (@(Test-SqlManiakSqlConfigurationCompliance -Inventory @($after,$after) -Baseline $baseline -AsOfUtc $now|Where-Object ComplianceStatus -ne Unknown).Count -eq 0) 'duplicate target'
Assert (@(Test-SqlManiakSqlConfigurationCompliance -Inventory @($after) -Baseline $baseline -AsOfUtc $now.AddDays(40)|Where-Object ComplianceStatus -ne Unknown).Count -eq 0) 'expired'
$partial=Obs @((Src ServerConfiguration 'max degree of parallelism' '8' '8' Partial))
Assert (@(Test-SqlManiakSqlConfigurationCompliance -Inventory @($partial) -Baseline $baseline -AsOfUtc $now|Where-Object ComplianceStatus -ne Unknown).Count -eq 0) 'partial'
Write-Output 'CA-03: PASS (exact scoped baseline, configured/effective, physical identity, expiry, partial)'
$d=@(Compare-SqlManiakSqlConfiguration -Before $before -After $after)
Assert (@($d|Where-Object {$_.Source -eq 'ServerConfiguration' -and $_.Field -eq 'Effective' -and $_.Change -eq 'DifferentObservedValue'}).Count -eq 1) 'drift'
Assert (@($d|Where-Object {$_.Source -eq 'TempDB' -and $_.Reason -eq 'PhysicalScopeNotComparable'}).Count -eq 1) 'physical drift'
$other=Obs @((Src ServerConfiguration 'max degree of parallelism' '16' '16')) NODE3 FCI-OTHER -2
Assert (@(Compare-SqlManiakSqlConfiguration -Before $before -After $other|Where-Object Change -ne NotComparable).Count -eq 0) 'no implicit cross instance'
Assert (@(Compare-SqlManiakSqlConfiguration -Before $before -After $other -AcrossInstances|Where-Object Change -eq DifferentObservedValue).Count -eq 2) 'explicit pair'
Write-Output 'CA-04: PASS (same-instance drift, explicit cross-instance pair, physical scope)'
$dir=Join-Path ([IO.Path]::GetTempPath()) ('sqlmaniak-ca-'+[guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($dir)
try{
 $p=Join-Path $dir before.json;$sim=Join-Path $dir simulated.json
 Export-SqlManiakSqlConfigurationSnapshot -Inventory @($before) -Path $p|Out-Null
 $read=Import-SqlManiakSqlConfigurationSnapshot -Path $p
 Assert ($read.Inventory[0].Target -eq 'FCI-LAB') 'round trip'
 Reject {Export-SqlManiakSqlConfigurationSnapshot -Inventory @($before) -Path $p} 'no overwrite'
 Export-SqlManiakSqlConfigurationSnapshot -Inventory @($before) -Path $sim -WhatIf|Out-Null
 Assert (-not (Test-Path $sim)) 'WhatIf'
 $e=Get-Content -LiteralPath $p -Raw|ConvertFrom-Json;$e.Payload=$e.Payload.Replace('FCI-LAB','TAMPER')
 $bad=Join-Path $dir bad.json;$e|ConvertTo-Json|Set-Content -LiteralPath $bad -Encoding utf8
 Reject {Import-SqlManiakSqlConfigurationSnapshot -Path $bad} 'tamper'
 Write-Output 'CA-05: PASS (snapshot, digest, WhatIf, no overwrite)'
 $escape=Obs @((Src ServerConfiguration 'max degree of parallelism' '=1+1 <script>' '8'))
 foreach($format in 'HTML','CSV','JSON'){
  $file=Join-Path $dir "report.$($format.ToLowerInvariant())"
  Export-SqlManiakSqlConfigurationReport -Inventory @($escape) -Baseline $baseline -CompareBefore $before -Format $format -Path $file -AsOfUtc $now|Out-Null
  $raw=Get-Content -LiteralPath $file -Raw
  Assert ($raw -match 'NonCompliant' -and $raw -match 'DifferentObservedValue') 'report'
  if($format -eq 'HTML'){Assert ($raw.Contains('&lt;script&gt;') -and -not $raw.Contains('<script>')) 'HTML escape'}
  if($format -eq 'CSV'){Assert ($raw.Contains("'=1+1")) 'CSV formula mitigation'}
 }
 Write-Output 'CA-06: PASS (HTML/CSV/JSON, compliance and drift, escaping)'
}finally{Remove-Item -LiteralPath $dir -Recurse -Force}
$queries=& $m {$script:CaQueries.Values}
foreach($q in $queries){Assert ($q -match '^\s*SELECT\b' -and $q -notmatch '\b(INSERT|UPDATE|DELETE|ALTER|DROP|TRUNCATE|EXEC|MERGE|BACKUP|RESTORE|DBCC)\b') 'read-only SQL'}
Assert ((& $m {$script:TraceQuery}) -ceq 'DBCC TRACESTATUS (-1) WITH NO_INFOMSGS;') 'only trace status command'
foreach($f in Get-ChildItem -Path $root -Recurse -File -Include '*.ps1','*.psm1','*.psd1'){
 $tokens=$null;$errors=$null;[void][Management.Automation.Language.Parser]::ParseFile($f.FullName,[ref]$tokens,[ref]$errors)
 Assert (@($errors).Count -eq 0) "AST $($f.Name)"
}
Write-Output 'CA-07: PASS (syntax, read-only query allowlist, synthetic regression; live integration NOT RUN)'
