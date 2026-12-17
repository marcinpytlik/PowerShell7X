#Requires -Version 7.4
$ErrorActionPreference='Stop'
Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'SQLManiak.SQLServer.ConfigurationAudit.psd1') -Force
$now=[datetimeoffset]::UtcNow
function New-Demo($value,$time){
 $s=[pscustomobject]@{Name='ServerConfiguration';Status='Observed';Reason='Synthetic';Rows=@([pscustomobject]@{Scope='Instance';Key='max degree of parallelism';Configured='8';Effective=$value})}
 New-SqlManiakSqlConfigurationObservation -Target 'FCI-DEMO' -ServerName 'FCI-DEMO' -PhysicalNode 'DEMO-NODE' -InstanceName 'MSSQLSERVER' -Build '16.0.9000.1' -Sources @($s) -StartedUtc $time -CompletedUtc $time.AddMinutes(1)
}
$before=New-Demo '4' $now.AddMinutes(-20)
$after=New-Demo '8' $now.AddMinutes(-2)
$dir=Join-Path ([IO.Path]::GetTempPath()) ('sqlmaniak-ca-demo-'+[guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($dir)
Export-SqlManiakSqlConfigurationSnapshot -Inventory @($before) -Path (Join-Path $dir before.json)
Export-SqlManiakSqlConfigurationSnapshot -Inventory @($after) -Path (Join-Path $dir after.json)
Export-SqlManiakSqlConfigurationReport -Inventory @($after) -CompareBefore $before -Path (Join-Path $dir report.html) -AsOfUtc $now
Compare-SqlManiakSqlConfiguration -Before $before -After $after | Format-Table
Write-Output "Synthetic output: $dir"
