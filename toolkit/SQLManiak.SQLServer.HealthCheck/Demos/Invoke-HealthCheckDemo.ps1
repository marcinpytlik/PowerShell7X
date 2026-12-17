#Requires -Version 7.4
$ErrorActionPreference='Stop'
Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'SQLManiak.SQLServer.HealthCheck.psd1') -Force
$now=[datetimeoffset]::UtcNow
function New-DemoEvidence($Stage,$State,$Signal,$Time){
 $s=[pscustomobject]@{Name='Databases';Status='Observed';Reason='Synthetic';Rows=@([pscustomobject]@{Key='DEMO_DB';Value=$State;Signal=$Signal})}
 New-SqlManiakSqlHealthObservation -Target 'FCI-DEMO' -RunId 'SYNTHETIC-CHANGE' -Stage $Stage -ServerName 'FCI-DEMO' -PhysicalNode 'DEMO-NODE' -InstanceName 'MSSQLSERVER' -Sections @($s) -StartedUtc $Time -CompletedUtc $Time.AddMinutes(1)
}
$before=@(New-DemoEvidence Before ONLINE OK $now.AddMinutes(-20))
$after=@(New-DemoEvidence After SUSPECT Problem $now.AddMinutes(-2))
$dir=Join-Path ([IO.Path]::GetTempPath()) ('sqlmaniak-hc-demo-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($dir)
Export-SqlManiakSqlHealthSnapshot -Inventory $before -Path (Join-Path $dir before.json)
Export-SqlManiakSqlHealthSnapshot -Inventory $after -Path (Join-Path $dir after.json)
Export-SqlManiakSqlHealthReport -Inventory $after -Before $before -Path (Join-Path $dir report.html) -AsOfUtc $now
Compare-SqlManiakSqlHealth -Before $before -After $after | Format-Table
Write-Output "Synthetic output: $dir"
