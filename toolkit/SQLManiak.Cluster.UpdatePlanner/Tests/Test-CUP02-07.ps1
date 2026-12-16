#Requires -Version 7.4
[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
& (Join-Path $PSScriptRoot 'Test-CUP01.ps1')
$root=Split-Path $PSScriptRoot -Parent
Import-Module (Join-Path $root 'SQLManiak.Cluster.UpdatePlanner.psd1') -Force
function Assert-True([bool]$Condition,[string]$Label) {if (-not $Condition) {throw "FAILED: $Label"}}
function Assert-Throws([scriptblock]$Action,[string]$Label) {
    $caught=$false
    try {& $Action | Out-Null} catch {$caught=$true}
    Assert-True $caught $Label
}
$now=[datetimeoffset]'2026-12-16T08:00:00Z'
function New-FullFixture([string]$Cluster,[string]$Prefix) {
    $n1="$Prefix-1";$n2="$Prefix-2"
    [pscustomobject]@{
        SchemaVersion=1;Cluster=$Cluster;StartedUtc=$now.AddMinutes(-2);ObservedUtc=$now.AddMinutes(-1);CollectionStatus='Stable'
        Nodes=@([pscustomobject]@{Name=$n1;State='Up'},[pscustomobject]@{Name=$n2;State='Up'})
        Groups=@([pscustomobject]@{Name='SQL Server';State='Online';OwnerNode=$n1},[pscustomobject]@{Name='<script>&';State='Online';OwnerNode=$n2})
        Resources=@([pscustomobject]@{Name='SQL Server';ResourceType='SQL Server';OwnerGroup='SQL Server';OwnerNode=$n1;State='Online'},
            [pscustomobject]@{Name='Cluster Name';ResourceType='Network Name';OwnerGroup='<script>&';OwnerNode=$n2;State='Online'})
    }
}
function Get-FullSchedule([object[]]$Obs) {
    Get-SqlManiakClusterUpdateSchedule -Observation $Obs -Friday '2026-12-18' -AsOfUtc $now
}
$a=New-FullFixture 'CL-A' 'NODEA'
$b=New-FullFixture 'CL-B' 'NODEB'
$s=Get-FullSchedule @($a,$b)
Assert-True ($s.Plan.Count -eq 4 -and $s.ClusterResults.Count -eq 2) 'multi-cluster count'
Assert-True (@($s.Plan | Where-Object {$_.PortfolioSameWindowNodeCount -eq 2 -and -not $_.ParallelExecutionAuthorized}).Count -eq 4) 'portfolio overlap'
$single=Get-FullSchedule @($a)
Assert-True ($single.Plan.Count -eq 2 -and $single.ClusterResults[0].Cluster -eq 'CL-A') 'single cluster, no string indexing'
$invalid=New-FullFixture 'CL-BAD' 'BAD';$invalid.Nodes=$null
$mixed=Get-FullSchedule @($a,$invalid,$b)
Assert-True ($mixed.Plan.Count -eq 4 -and $mixed.ClusterResults[1].Status -eq 'Error' -and $mixed.ClusterResults[2].Cluster -eq 'CL-B') 'isolated malformed cluster'
Assert-Throws {Get-FullSchedule @($a,$a)} 'duplicate cluster'
Assert-Throws {Get-SqlManiakClusterUpdateSchedule -ClusterName @('CL-A','cl-a') -Friday '2026-12-18'} 'reject duplicate before live provider'
Assert-Throws {Get-SqlManiakClusterUpdateSchedule -ClusterName 'CL-A' -Friday '2026-12-19'} 'invalid date before live provider'
Write-Output 'CUP-02: PASS (multiple clusters, overlap, singleton, failure isolation, input guard)'
$safety=[pscustomobject]@{
    SchemaVersion=1;Cluster='CL-A';StartedUtc=$now.AddMinutes(-1);ObservedUtc=$now;QuorumStatus='Observed';QuorumType='NodeAndFileShareMajority';QuorumResource='Synthetic witness'
    EngineOwners=@([pscustomobject]@{Resource='SQL Server';Status='Observed';PossibleOwners=@('NODEA-1','NODEA-2')})
}
$check=@(Test-SqlManiakClusterSafetyEvidence -Observation $a -SafetyObservation $safety -AsOfUtc $now)
Assert-True ($check[0].EngineOwnerEvidence -eq 'OtherEngineOwnerCandidateObserved' -and $check[0].Candidates[0] -eq 'NODEA-2' -and $check[0].QuorumHealth -eq 'NotAssessed' -and -not $check[0].ExecutionAuthorized) 'candidate not readiness'
$safety.EngineOwners[0].PossibleOwners=@('NODEA-1')
$check=@(Test-SqlManiakClusterSafetyEvidence -Observation $a -SafetyObservation $safety -AsOfUtc $now)
Assert-True ($check[0].EngineOwnerEvidence -eq 'NoCommonEngineOwnerCandidateObserved') 'no alternative'
$safety.StartedUtc=$now.AddMinutes(-20)
$check=@(Test-SqlManiakClusterSafetyEvidence -Observation $a -SafetyObservation $safety -AsOfUtc $now)
Assert-True ($check[0].EngineOwnerEvidence -eq 'Unknown' -and $check[0].QuorumEvidence -eq 'Unknown') 'stale safety read'
Write-Output 'CUP-03: PASS (quorum coverage, possible engine owners, uncertainty, no readiness claim)'
$win=[pscustomobject]@{
    SchemaVersion=1;ComputerName='NODEA-1';RequestedComputerName='NODEA-1';StartedUtc=$now.AddMinutes(-2).ToString('o');CompletedUtc=$now.ToString('o')
    Sources=@([pscustomobject]@{Source='SystemState';Status='Partial';Records=@([pscustomobject]@{FullBuild='20348.200';BuildStatus='Observed';RebootAssessment='SignalObserved'})})
}
$enriched=Add-SqlManiakClusterWindowsEvidence -Schedule $s -Inventory @($win) -AsOfUtc $now
$enriched.Plan | Select-Object Node,WindowsEvidenceStatus,WindowsEvidenceReason,WindowsFullBuild,WindowsRebootAssessment,WindowsCompliance | Format-Table -AutoSize | Out-Host
Assert-True ($enriched.Plan[0].WindowsFullBuild -eq '20348.200' -and $enriched.Plan[0].WindowsRebootAssessment -eq 'SignalObserved' -and $enriched.Plan[0].WindowsCompliance -eq 'NotAssessed' -and $enriched.Plan[1].WindowsEvidenceStatus -eq 'Unknown') 'Windows evidence only'
Assert-True ($null -eq $s.Plan[0].PSObject.Properties['WindowsFullBuild']) 'original schedule unchanged'
$duplicates=Add-SqlManiakClusterWindowsEvidence -Schedule $s -Inventory @($win,$win) -AsOfUtc $now
Assert-True ($duplicates.Plan[0].WindowsEvidenceStatus -eq 'Unknown') 'ambiguous inventory'
Write-Output 'CUP-04: PASS (physical identity, build, reboot evidence, unknown, no compliance inference)'
$directory=Join-Path ([IO.Path]::GetTempPath()) ('sqlmaniak-cup-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($directory)
try {
    $evil=New-FullFixture '=1+1' 'SYNTH'
    $reportSchedule=Get-FullSchedule @($a,$evil,$invalid)
    $html=Join-Path $directory 'schedule.html';$json=Join-Path $directory 'schedule.json';$csv=Join-Path $directory 'schedule.csv';$txt=Join-Path $directory 'draft.txt';$sim=Join-Path $directory 'whatif.json'
    Export-SqlManiakClusterUpdateSchedule -Schedule $reportSchedule -Format JSON -Path $sim -WhatIf | Out-Null
    Assert-True (-not (Test-Path -LiteralPath $sim)) 'WhatIf'
    Export-SqlManiakClusterUpdateSchedule -Schedule $reportSchedule -Format HTML -Path $html | Out-Null
    Export-SqlManiakClusterUpdateSchedule -Schedule $reportSchedule -Format JSON -Path $json | Out-Null
    Export-SqlManiakClusterUpdateSchedule -Schedule $reportSchedule -Format CSV -Path $csv | Out-Null
    Export-SqlManiakClusterUpdateSchedule -Schedule $reportSchedule -Format Text -Path $txt | Out-Null
    $h=Get-Content -LiteralPath $html -Raw
    Assert-True ($h.Contains('&lt;script&gt;&amp;') -and -not $h.Contains('<script>') -and $h.Contains('CL-BAD')) 'escaped HTML and failed cluster'
    $j=Get-Content -LiteralPath $json -Raw | ConvertFrom-Json
    Assert-True ($j.Rows.Count -eq 7) 'JSON coverage'
    $c=@(Import-Csv -LiteralPath $csv)
    Assert-True (@($c | Where-Object Cluster -eq "'=1+1").Count -eq 3) 'CSV formula mitigation'
    Assert-True ((Get-Content -LiteralPath $txt -Raw).Contains('BRAK') -or (Get-Content -LiteralPath $txt -Raw).Contains('CL-BAD')) 'email draft coverage'
    $digest=(Get-FileHash -LiteralPath $html).Hash
    Assert-Throws {Export-SqlManiakClusterUpdateSchedule -Schedule $reportSchedule -Format HTML -Path $html} 'no overwrite'
    Assert-True ((Get-FileHash -LiteralPath $html).Hash -eq $digest) 'unchanged artifact'
    Assert-Throws {Export-SqlManiakClusterUpdateSchedule -Schedule $reportSchedule -Format JSON -Path 'relative.json'} 'reject relative'
} finally {Remove-Item -LiteralPath $directory -Recurse -Force}
Write-Output 'CUP-05: PASS (JSON/CSV/HTML/email draft, escape, formula mitigation, WhatIf, no overwrite)'
$same=@(Compare-SqlManiakClusterUpdateSchedule -Before $s -After (Get-FullSchedule @($a,$b)))
Assert-True ($same.Count -eq 4 -and @($same | Where-Object ComparisonStatus -eq 'UnchangedObserved').Count -eq 4) 'unchanged not approval'
$changed=New-FullFixture 'CL-A' 'NODEA'
$changed.Groups[0].OwnerNode='NODEA-2';$changed.Resources[0].OwnerNode='NODEA-2'
$d=@(Compare-SqlManiakClusterUpdateSchedule -Before $s -After (Get-FullSchedule @($changed,$b)))
Assert-True (@($d | Where-Object ComparisonStatus -eq 'Changed').Count -eq 2 -and @($d | Where-Object ExecutionAuthorized -eq $true).Count -eq 0) 'ownership changed'
$d=@(Compare-SqlManiakClusterUpdateSchedule -Before $s -After (Get-FullSchedule @($invalid,$b)))
Assert-True (@($d | Where-Object ComparisonStatus -eq 'Unknown').Count -ge 2) 'missing cluster uncertain'
Write-Output 'CUP-06: PASS (comparison, ownership drift, missing evidence, no authorization)'
$files=@(Get-ChildItem -LiteralPath (Join-Path $root 'Private') -Filter '*.ps1' -File)
$clusterCalls=@(foreach ($file in $files) {
    $tokens=$null;$errors=$null
    $ast=[System.Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$tokens,[ref]$errors)
    Assert-True ($errors.Count -eq 0) "AST $($file.Name)"
    $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.CommandAst]},$true) | ForEach-Object {$_.GetCommandName()} | Where-Object {$_ -like 'FailoverClusters\*'}
})
Assert-True ($clusterCalls.Count -eq 2 -and @($clusterCalls | Where-Object {$_ -notin 'FailoverClusters\Get-ClusterQuorum','FailoverClusters\Get-ClusterOwnerNode'}).Count -eq 0) 'read-only safety providers'
Assert-True (@(Get-Command -Module SQLManiak.Cluster.UpdatePlanner).Count -eq 8) 'public exports'
Write-Output 'CUP-07: PASS (offline regression, provider AST and integrated workflow; live integration NOT RUN)'
