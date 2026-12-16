#Requires -Version 7.4
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$root=Split-Path $PSScriptRoot -Parent
$loaded=@(Get-Module SqlServer).Count
$m=Import-Module (Join-Path $root 'SQLManiak.SQLServer.HealthCheck.psd1') -Force -PassThru
function Assert([bool]$Ok,[string]$Label){if(-not $Ok){throw "FAILED: $Label"}}
function Reject([scriptblock]$Action,[string]$Label){$caught=$false;try{& $Action|Out-Null}catch{$caught=$true};Assert $caught $Label}
Assert (@(Get-Command -Module SQLManiak.SQLServer.HealthCheck).Count -eq 7) 'exports'
Assert (@(Get-Module SqlServer).Count -eq $loaded) 'inert import'
Reject {Get-SqlManiakSqlHealthInventory -ServerInstance 'host;Encrypt=False' -RunId 'X' -Stage Before} 'injection'
Reject {Get-SqlManiakSqlHealthInventory -ServerInstance @('host','HOST') -RunId 'X' -Stage Before} 'duplicate'
Reject {Get-SqlManiakSqlHealthInventory -ServerInstance 'host,65536' -RunId 'X' -Stage Before} 'port'
$c=& $m {New-HcConnection -Endpoint 'tcp:LAB,1433' -Timeout 10 -MultiSubnet $true}
$b=[Data.Common.DbConnectionStringBuilder]::new();$b.psbase.ConnectionString=$c
Assert ($b.get_Item('Encrypt') -eq 'True' -and $b.get_Item('TrustServerCertificate') -eq 'False' -and $b.get_Item('Integrated Security') -eq 'True' -and -not $b.ContainsKey('Password')) 'TLS'
$id=[pscustomobject]@{ServerName='FCI-LAB';PhysicalNode='NODE1';InstanceName='MSSQLSERVER'}
$r=[pscustomobject]@{ServerName='FCI-LAB';PhysicalNode='NODE1';InstanceName='MSSQLSERVER';Key='DB1';Value='ONLINE';Signal='OK'}
$project=& $m {param($r,$i) ConvertFrom-HcRows -Section Databases -Rows @($r) -Identity $i} $r $id
Assert ($project.Status -eq 'Observed') 'projection'
$empty=& $m {param($i) ConvertFrom-HcRows -Section Jobs -Rows @() -Identity $i} $id
Assert ($empty.Status -eq 'Unknown') 'empty not healthy'
$r.PhysicalNode='NODE2'
Reject {& $m {param($r,$i) ConvertFrom-HcRows -Section Databases -Rows @($r) -Identity $i} $r $id} 'identity mismatch'
Write-Output 'HC-01/02: PASS (inert import, explicit endpoints, TLS, fixed row projection, unknown coverage)'
$now=[datetimeoffset]'2026-02-01T12:00:00Z'
function Section([string]$Name,[string]$Value,[string]$Signal='OK',[string]$Status='Observed',[string]$Key='DB1'){
 [pscustomobject]@{Name=$Name;Status=$Status;Reason='Synthetic';Rows=@([pscustomobject]@{Key=$Key;Value=$Value;Signal=$Signal})}
}
function Obs([string]$Stage,[object[]]$Sections,[string]$Node='NODE1',[string]$Run='LAB-01',[string]$Server='FCI-LAB'){
 $time=if($Stage -eq 'Before'){$now.AddMinutes(-20)}else{$now.AddMinutes(-2)}
 New-SqlManiakSqlHealthObservation -Target 'FCI-LAB' -RunId $Run -Stage $Stage -ServerName $Server -PhysicalNode $Node -InstanceName 'MSSQLSERVER' -Sections $Sections -StartedUtc $time -CompletedUtc $time.AddMinutes(1)
}
$before=Obs Before @((Section Databases ONLINE),(Section Configuration '100' Info Observed 'max memory'),(Section Storage 'vol free=100'),(Section Engine '16.0.9000.1' Info Observed Build))
$after=Obs After @((Section Databases SUSPECT Problem),(Section Configuration '200' Info Observed 'max memory'),(Section Storage 'vol free=50'),(Section Engine '16.0.9000.2' Info Observed Build),(Section ErrorLog 'Reviewed externally' Info ManualReview 'ticket')) NODE2
$a=@(Test-SqlManiakSqlHealth -Inventory @($after) -AsOfUtc $now)
Assert (@($a|Where-Object {$_.Section -eq 'Databases' -and $_.Assessment -eq 'Finding'}).Count -eq 1) 'positive problem'
Assert (@($a|Where-Object {$_.Section -eq 'Jobs' -and $_.Assessment -eq 'Unknown'}).Count -eq 1) 'missing source'
Assert (@($a|Where-Object {$_.Section -eq 'ErrorLog' -and $_.Assessment -eq 'Review'}).Count -eq 1) 'manual review'
Assert (@($a|Where-Object ExecutionAuthorized).Count -eq 0) 'never authorized'
Assert (@(Test-SqlManiakSqlHealth -Inventory @($after) -AsOfUtc $now.AddDays(1)|Where-Object Assessment -ne 'Unknown').Count -eq 0) 'stale'
$partial=Obs After @((Section Databases SUSPECT Problem Partial))
Assert (@(Test-SqlManiakSqlHealth -Inventory @($partial) -AsOfUtc $now|Where-Object Assessment -eq Finding).Count -eq 1) 'positive partial finding'
Reject {Obs After @((Section WSFC Up OK))} 'manual cannot claim healthy'
Reject {Obs After @((Section Jobs Enabled),(Section Jobs Enabled))} 'duplicate source'
Write-Output 'HC-03: PASS (positive findings, freshness, manual boundary, missing and partial sources)'
$d=@(Compare-SqlManiakSqlHealth -Before @($before) -After @($after))
Assert (@($d|Where-Object {$_.Section -eq 'Databases' -and $_.Change -eq 'NewFinding'}).Count -eq 1) 'new finding'
Assert (@($d|Where-Object {$_.Section -eq 'Configuration' -and $_.Change -eq 'StateChangedReview'}).Count -eq 1) 'configuration drift'
Assert (@($d|Where-Object {$_.Section -eq 'Engine' -and $_.Change -eq 'ObservedDifference'}).Count -eq 1) 'build change'
Assert (@($d|Where-Object {$_.Section -eq 'Storage' -and $_.Reason -eq 'PhysicalNodeChanged'}).Count -eq 1) 'node switch'
$wrong=Obs After @((Section Databases ONLINE)) NODE1 'OTHER'
Assert (@(Compare-SqlManiakSqlHealth -Before @($before) -After @($wrong)|Where-Object Change -ne NotComparable).Count -eq 0) 'mixed run'
$missing=Obs After @((Section Databases ONLINE OK Observed 'DB2'))
Assert (@(Compare-SqlManiakSqlHealth -Before @($before) -After @($missing)|Where-Object {$_.Section -eq 'Databases' -and $_.Change -eq 'NotComparable'}).Count -eq 2) 'missing and new visible key'
Reject {Compare-SqlManiakSqlHealth -Before @($after) -After @($before)} 'reversed stage'
Write-Output 'HC-04: PASS (pre/post, negative changes, scope, missing keys, physical node drift)'
$dir=Join-Path ([IO.Path]::GetTempPath()) ('sqlmaniak-hc-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($dir)
try{
 $p=Join-Path $dir before.json;$sim=Join-Path $dir simulated.json
 Export-SqlManiakSqlHealthSnapshot -Inventory @($before) -Path $p|Out-Null
 $read=Import-SqlManiakSqlHealthSnapshot -Path $p
 Assert ($read.Inventory[0].RunId -eq 'LAB-01') 'round trip'
 Reject {Export-SqlManiakSqlHealthSnapshot -Inventory @($before) -Path $p} 'no overwrite'
 Export-SqlManiakSqlHealthSnapshot -Inventory @($before) -Path $sim -WhatIf|Out-Null
 Assert (-not (Test-Path $sim)) 'WhatIf'
 $e=Get-Content -LiteralPath $p -Raw|ConvertFrom-Json;$e.Payload=$e.Payload.Replace('ONLINE','SUSPECT')
 $bad=Join-Path $dir bad.json;$e|ConvertTo-Json|Set-Content -LiteralPath $bad -Encoding utf8
 Reject {Import-SqlManiakSqlHealthSnapshot -Path $bad} 'tamper'
 Reject {Export-SqlManiakSqlHealthSnapshot -Inventory @($before) -Path 'relative.json'} 'relative'
 Write-Output 'HC-05: PASS (versioned snapshot, SHA256, local path, WhatIf, no overwrite)'
 $escape=Obs After @((Section Databases '=1+1 <script>' Problem))
 foreach($format in 'HTML','CSV','JSON'){
  $file=Join-Path $dir "report.$($format.ToLowerInvariant())"
  Export-SqlManiakSqlHealthReport -Inventory @($escape) -Before @($before) -Format $format -Path $file -AsOfUtc $now|Out-Null
  $raw=Get-Content -LiteralPath $file -Raw
  Assert ($raw -match 'NewFinding') 'delta report'
  if($format -eq 'HTML'){Assert ($raw.Contains('&lt;script&gt;') -and -not $raw.Contains('<script>')) 'HTML escape'}
  if($format -eq 'CSV'){Assert ($raw.Contains("'=1+1")) 'CSV formula mitigation'}
 }
 Write-Output 'HC-06: PASS (HTML/CSV/JSON, delta, escaping)'
}finally{Remove-Item -LiteralPath $dir -Recurse -Force}
$queries=& $m {$script:HcQueries.Values}
foreach($q in $queries){Assert ($q -match '^\s*SELECT\b' -and $q -notmatch '\b(INSERT|UPDATE|DELETE|ALTER|DROP|TRUNCATE|EXEC|MERGE|BACKUP|RESTORE|DBCC)\b') 'read-only SQL'}
foreach($f in Get-ChildItem -Path $root -Recurse -File -Include '*.ps1','*.psm1','*.psd1'){
 $tokens=$null;$errors=$null;[void][Management.Automation.Language.Parser]::ParseFile($f.FullName,[ref]$tokens,[ref]$errors)
 Assert (@($errors).Count -eq 0) "AST $($f.Name)"
}
Write-Output 'HC-07: PASS (read-only query contract, syntax, synthetic regression; live integration NOT RUN)'
