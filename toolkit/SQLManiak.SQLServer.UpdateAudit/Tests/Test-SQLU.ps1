#Requires -Version 7.4
[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$root=Split-Path $PSScriptRoot -Parent
$beforeModules=@(Get-Module SqlServer).Count
$module=Import-Module (Join-Path $root 'SQLManiak.SQLServer.UpdateAudit.psd1') -Force -PassThru
function Assert-True([bool]$Condition,[string]$Label) {if (-not $Condition) {throw "FAILED: $Label"}}
function Assert-Throws([scriptblock]$Action,[string]$Label) {
    $caught=$false
    try {& $Action | Out-Null} catch {$caught=$true}
    Assert-True $caught $Label
}
Assert-True (@(Get-Command -Module SQLManiak.SQLServer.UpdateAudit).Count -eq 12) 'public exports'
Assert-True (@(Get-Module SqlServer).Count -eq $beforeModules) 'no provider initialization'
$now=[datetimeoffset]'2026-02-03T12:00:00Z'
function New-EngineRow([string]$Build,[string]$Node) {
    [pscustomobject]@{ServerName='FCI-LAB\INST1';MachineName='FCI-LAB';PhysicalNode=$Node;InstanceName='INST1';ProductVersion=$Build;ProductLevel='RTM';ProductUpdateLevel='CU-SYNTHETIC';ProductUpdateReference='KB9999901';ProductBuildType=$null;Edition='Synthetic Enterprise <script>&';EngineEdition=3;IsClustered=1;IsHadrEnabled=0}
}
$engine=ConvertTo-SqlManiakSqlServerObservation -RequestedInstance 'FCI-LAB\INST1' -Row (New-EngineRow '16.0.9000.1' 'NODE1') -ObservedUtc $now.AddMinutes(-2)
Assert-True ($engine.Status -eq 'Observed' -and $engine.PhysicalNode -eq 'NODE1' -and $engine.ProductVersion -eq '16.0.9000.1' -and $engine.IsClustered -eq 'Yes' -and $engine.AgStatus -eq 'NotRequested') 'engine projection'
$r=New-EngineRow '16.0.9000.1' 'NODE1';$r.InstanceName=$null
$default=ConvertTo-SqlManiakSqlServerObservation -RequestedInstance 'FCI-LAB' -Row $r -ObservedUtc $now
Assert-True ($default.InstanceName -eq 'MSSQLSERVER') 'default instance'
$bad=ConvertTo-SqlManiakSqlServerObservation -RequestedInstance 'LAB2' -Row (New-EngineRow 'nonsense' 'NODE2') -ObservedUtc $now
Assert-True ($bad.Status -eq 'Partial') 'invalid build'
$r=New-EngineRow '16.0.9000.1' 'NODE1';$r.EngineEdition=5
$unsupported=ConvertTo-SqlManiakSqlServerObservation -RequestedInstance 'LAB2' -Row $r -ObservedUtc $now
Assert-True ($unsupported.Status -eq 'Partial') 'unsupported engine edition'
Assert-Throws {Get-SqlManiakSqlServerBatch -ServerInstance @('LAB','lab')} 'duplicates before provider'
Assert-Throws {Get-SqlManiakSqlServerInventory -ServerInstance 'LAB;TrustServerCertificate=True'} 'reject connection injection'
Assert-Throws {Get-SqlManiakSqlServerInventory -ServerInstance 'LAB,99999'} 'reject invalid port'
$connection=& $module {New-SqlAuditConnectionString -Endpoint 'tcp:FCI-LAB,1433' -ConnectionTimeout 10 -MultiSubnetFailover $true}
$b=[Data.Common.DbConnectionStringBuilder]::new();$b.psbase.ConnectionString=$connection
Assert-True ($b.get_Item('Integrated Security') -eq 'True' -and $b.get_Item('Encrypt') -eq 'True' -and $b.get_Item('TrustServerCertificate') -eq 'False' -and $b.get_Item('MultiSubnetFailover') -eq 'True' -and -not $b.ContainsKey('Password')) 'TLS and Windows auth'
$agrow=[pscustomobject]@{ServerName=$engine.ServerName;PhysicalNode=$engine.PhysicalNode;GroupName='AG-LAB';ReplicaServerName='FCI-LAB\INST1';LocalRole='PRIMARY';OperationalState='ONLINE'}
$ag=& $module {param($e,$r) ConvertTo-SqlAuditAgEvidence -Engine $e -Rows @($r)} $engine $agrow
Assert-True ($ag.Status -eq 'LocalRowsObserved' -and $ag.Rows[0].LocalRole -eq 'PRIMARY') 'local AG row'
$emptyAg=& $module {param($e) ConvertTo-SqlAuditAgEvidence -Engine $e -Rows @()} $engine
Assert-True ($emptyAg.Status -eq 'Unknown') 'empty AG visibility unknown'
$agrow.PhysicalNode='NODE2'
Assert-Throws {& $module {param($e,$r) ConvertTo-SqlAuditAgEvidence -Engine $e -Rows @($r)} $engine $agrow} 'AG identity mismatch'
Write-Output 'SQLU-01/02: PASS (inert import, build projection, identity, default instance, unsupported edition, endpoint guard, TLS connection policy, batch validation; live NOT RUN)'
$catalog=@([pscustomobject]@{Build='16.0.9000.1';Label='SYNTHETIC CU';KB='KB9999901'})
Assert-True ((Resolve-SqlManiakSqlServerBuild -Build '16.0.9000.1' -Catalog $catalog).CatalogStatus -eq 'ExactMatch') 'exact catalog'
Assert-True ((Resolve-SqlManiakSqlServerBuild -Build '16.0.9000.2' -Catalog $catalog).CatalogStatus -eq 'Unknown') 'no nearest match'
function New-Component([string]$Node,[string]$Patch,[string]$Status='Observed') {
    [pscustomobject]@{SchemaVersion=1;ComputerName=$Node;ObservedUtc=$now.AddMinutes(-1).ToString('o');EvidenceKind='LocalRegistry';ComplianceStatus='NotAssessed'
        Sources=@(
            [pscustomobject]@{Source='SQL';Status='Observed';Records=@([pscustomobject]@{Component='SQL';InstanceName='INST1';InstanceId='MSSQL16.INST1';RegistryPatchLevel=$Patch;RegistryVersion=$Patch;Edition='Synthetic';Status=$Status})},
            [pscustomobject]@{Source='OLAP';Status='Unknown';Records=@()}
        )}
}
$n1=New-Component 'NODE1' '16.0.9000.1'
$n2=New-Component 'NODE2' '16.0.8999.1'
$pairs=@(Compare-SqlManiakSqlServerFciNode -ClusterName 'FCI-LAB' -Nodes @('NODE1','NODE2','NODE3') -InstanceName 'INST1' -ComponentInventory @($n1,$n2) -EngineObservation $engine -AsOfUtc $now)
Assert-True ($pairs.Count -eq 3 -and $pairs[0].ComparisonStatus -eq 'DifferentRegistryPatchLevel' -and $pairs[0].RunningEngineBuild -eq '16.0.9000.1' -and $pairs[0].RunningPhysicalNode -eq 'NODE1') 'FCI registry versus engine'
Assert-True (@($pairs | Where-Object ComparisonStatus -eq NotComparable).Count -eq 2 -and @($pairs | Where-Object ExecutionAuthorized -eq $true).Count -eq 0) 'missing node and no execution'
Assert-Throws {Compare-SqlManiakSqlServerFciNode -ClusterName 'FCI-LAB' -Nodes @('NODE1','node1') -InstanceName 'INST1' -ComponentInventory @($n1) -AsOfUtc $now} 'duplicate FCI nodes'
Write-Output 'SQLU-03: PASS (exact catalog, component evidence, FCI pairs, missing node, no readiness claim)'
$baseline=[pscustomobject]@{SchemaVersion=1;BaselineId='SYNTHETIC';ApprovedBy='Synthetic operator';ValidFromUtc='2026-02-01T00:00:00Z';ValidUntilUtc='2026-03-01T00:00:00Z';MaxAgeHours=24
    Targets=@([pscustomobject]@{RequestedInstance='FCI-LAB\INST1';ServerName='FCI-LAB\INST1';ApprovedBuilds=@('16.0.9000.1')})}
$ok=@(Test-SqlManiakSqlServerCompliance -Inventory @($engine) -Baseline $baseline -AsOfUtc $now)
Assert-True ($ok[0].ComplianceStatus -eq 'Compliant') 'approved exact'
$r2=ConvertTo-SqlManiakSqlServerObservation -RequestedInstance 'FCI-LAB\INST1' -Row (New-EngineRow '16.0.9999.1' 'NODE2') -ObservedUtc $now
$wrong=@(Test-SqlManiakSqlServerCompliance -Inventory @($r2) -Baseline $baseline -AsOfUtc $now)
Assert-True ($wrong[0].ComplianceStatus -eq 'NonCompliant') 'higher unapproved build not compliant'
$unknown=@(Test-SqlManiakSqlServerCompliance -Inventory @() -Baseline $baseline -AsOfUtc $now)
Assert-True ($unknown[0].ComplianceStatus -eq 'Unknown') 'missing scoped target'
$duplicate=@(Test-SqlManiakSqlServerCompliance -Inventory @($engine,$engine) -Baseline $baseline -AsOfUtc $now)
Assert-True ($duplicate[0].ComplianceStatus -eq 'Unknown') 'ambiguous target'
$expired=@(Test-SqlManiakSqlServerCompliance -Inventory @($engine) -Baseline $baseline -AsOfUtc $now.AddMonths(1))
Assert-True ($expired[0].ComplianceStatus -eq 'Unknown') 'expired policy'
Write-Output 'SQLU-04: PASS (explicit allowlist, higher unapproved build, missing/duplicate scope, expiry)'
$dir=Join-Path ([IO.Path]::GetTempPath()) ('sqlmaniak-sqlu-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($dir)
try {
    $basePath=Join-Path $dir 'baseline.json'
    ConvertTo-Json -InputObject $baseline -Depth 10 | Set-Content -LiteralPath $basePath -Encoding utf8
    $loaded=Import-SqlManiakSqlServerBaseline -Path $basePath
    Assert-True ($loaded.BaselineId -eq 'SYNTHETIC') 'baseline JSON import'
    $before=Join-Path $dir 'before.json';$after=Join-Path $dir 'after.json'
    Export-SqlManiakSqlServerSnapshot -Path $before -EngineInventory @($engine) -ComponentInventory @($n1,$n2) | Out-Null
    $n2b=New-Component 'NODE2' '16.0.9000.1';$n2b.ObservedUtc=$now.ToString('o')
    Export-SqlManiakSqlServerSnapshot -Path $after -EngineInventory @($r2) -ComponentInventory @($n1,$n2b) | Out-Null
    $s1=Import-SqlManiakSqlServerSnapshot -Path $before;$s2=Import-SqlManiakSqlServerSnapshot -Path $after
    $delta=@(Compare-SqlManiakSqlServerSnapshot -Before $s1 -After $s2)
    Assert-True (@($delta | Where-Object {$_.Source -eq 'RunningEngine' -and $_.ComparisonStatus -eq 'DifferentObservedBuild' -and $_.PhysicalNodeChange -eq 'DifferentObservedNode'}).Count -eq 1) 'running change'
    Assert-True (@($delta | Where-Object {$_.Target -eq 'NODE2' -and $_.ComparisonStatus -eq 'DifferentRegistryPatchLevel'}).Count -eq 1) 'registry change'
    $tampered=Join-Path $dir 'tampered.json'
    $e=Get-Content -LiteralPath $before -Raw | ConvertFrom-Json
    $e.PayloadJson=$e.PayloadJson.Replace('16.0.9000.1','16.0.9999.9')
    ConvertTo-Json -InputObject $e -Depth 5 | Set-Content -LiteralPath $tampered -Encoding utf8
    Assert-Throws {Import-SqlManiakSqlServerSnapshot -Path $tampered} 'checksum'
    $sim=Join-Path $dir 'simulate.json'
    Export-SqlManiakSqlServerSnapshot -Path $sim -EngineInventory @($engine) -WhatIf | Out-Null
    Assert-True (-not (Test-Path -LiteralPath $sim)) 'snapshot WhatIf'
    Write-Output 'SQLU-05: PASS (snapshot round trip, checksum, separate engine/registry delta, WhatIf)'
    $html=Join-Path $dir 'report.html';$json=Join-Path $dir 'report.json';$csv=Join-Path $dir 'report.csv'
    $formula=New-EngineRow '16.0.9000.1' 'NODE1';$formula.ProductLevel='=1+1'
    $escape=ConvertTo-SqlManiakSqlServerObservation -RequestedInstance 'FCI-LAB\INST1' -Row $formula -ObservedUtc $now
    $opts=@{EngineInventory=@($escape);ComponentInventory=@($n1,$n2);Compliance=$ok;FciComparison=$pairs;SnapshotDelta=$delta}
    Export-SqlManiakSqlServerReport @opts -Format HTML -Path $html | Out-Null
    Export-SqlManiakSqlServerReport @opts -Format JSON -Path $json | Out-Null
    Export-SqlManiakSqlServerReport @opts -Format CSV -Path $csv | Out-Null
    $h=Get-Content -LiteralPath $html -Raw
    Assert-True ($h.Contains('&lt;script&gt;&amp;') -and -not $h.Contains('<script>') -and $h.Contains('SuppliedFCI') -and $h.Contains('SuppliedCompliance')) 'HTML escape and coverage'
    $c=@(Import-Csv -LiteralPath $csv)
    Assert-True (@($c | Where-Object {$_.Kind -eq 'RunningEngine' -and $_.Detail.StartsWith("'=1+1")}).Count -eq 1) 'formula mitigation'
    $digest=(Get-FileHash -LiteralPath $html).Hash
    Assert-Throws {Export-SqlManiakSqlServerReport @opts -Format HTML -Path $html} 'no overwrite'
    Assert-True ((Get-FileHash -LiteralPath $html).Hash -eq $digest) 'original artifact stable'
    Assert-Throws {Export-SqlManiakSqlServerReport @opts -Format JSON -Path 'relative.json'} 'reject relative'
    Write-Output 'SQLU-06: PASS (HTML/CSV/JSON, escaped values, formula mitigation, no overwrite)'
} finally {Remove-Item -LiteralPath $dir -Recurse -Force}
$providerCalls=@(foreach ($file in (Get-ChildItem -LiteralPath (Join-Path $root 'Private') -Filter '*.ps1' -File)) {
    $tokens=$null;$errors=$null
    $ast=[System.Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$tokens,[ref]$errors)
    Assert-True ($errors.Count -eq 0) "AST $($file.Name)"
    foreach ($cmd in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.CommandAst]},$true)) {
        if ($cmd.GetCommandName() -like 'SqlServer\*') {$cmd.Extent.Text}
    }
    foreach ($member in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.InvokeMemberExpressionAst]},$true)) {
        if ($member.Member.Extent.Text -eq 'OpenSubKey') {Assert-True ($member.Arguments.Count -eq 2 -and $member.Arguments[1].Extent.Text -ceq '$false') 'registry read-only'}
    }
})
Assert-True ($providerCalls.Count -eq 2 -and @($providerCalls | Where-Object {$_ -notmatch '^SqlServer\\Invoke-Sqlcmd.*-Query \$script:SqlAudit(Engine|Ag)Query.*-DisableCommands -DisableVariables'}).Count -eq 0) 'fixed SQL queries'
$queryCheck=& $module { @($script:SqlAuditEngineQuery,$script:SqlAuditAgQuery) }
Assert-True (@($queryCheck | Where-Object {$_ -notmatch '^\s*SELECT\b' -or $_ -match '\b(INSERT|UPDATE|DELETE|ALTER|DROP|EXEC(?:UTE)?|CREATE|MERGE|TRUNCATE|GRANT|REVOKE|DENY)\b'}).Count -eq 0) 'read-only SQL statement allowlist'
Write-Output 'SQLU-07: PASS (offline regression, read-only provider AST, synthetic fixtures; live integration NOT RUN)'
