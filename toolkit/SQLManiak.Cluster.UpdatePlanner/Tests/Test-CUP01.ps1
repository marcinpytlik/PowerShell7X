#Requires -Version 7.4
[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$root=Split-Path $PSScriptRoot -Parent
$manifest=Join-Path $root 'SQLManiak.Cluster.UpdatePlanner.psd1'
$loadedBefore=@(Get-Module FailoverClusters).Count
Import-Module $manifest -Force
function Assert-True([bool]$Condition,[string]$Label) { if (-not $Condition) { throw "FAILED: $Label" } }
function Assert-Throws([scriptblock]$Action,[string]$Label) {
    $caught=$false
    try { & $Action | Out-Null } catch { $caught=$true }
    Assert-True $caught $Label
}
Assert-True (@(Get-Command -Module SQLManiak.Cluster.UpdatePlanner).Count -eq 2) 'exports'
Assert-True (@(Get-Module FailoverClusters).Count -eq $loadedBefore) 'inert import'
$now=[datetimeoffset]'2026-12-16T08:00:00Z'
function New-Fixture {
    [pscustomobject]@{
        SchemaVersion=1;Cluster='SYNTHETIC-FCI';StartedUtc=$now.AddMinutes(-2);ObservedUtc=$now.AddMinutes(-1);CollectionStatus='Stable'
        Nodes=@([pscustomobject]@{Name='NODE1';State='Up'},[pscustomobject]@{Name='NODE2';State='Up'})
        Groups=@([pscustomobject]@{Name='SQL Server (INST01)';State='Online';OwnerNode='NODE1'},[pscustomobject]@{Name='Cluster Group';State='Online';OwnerNode='NODE2'})
        Resources=@([pscustomobject]@{Name='SQL Server (INST01)';ResourceType='SQL Server';OwnerGroup='SQL Server (INST01)';OwnerNode='NODE1';State='Online'},
            [pscustomobject]@{Name='Cluster Name';ResourceType='Network Name';OwnerGroup='Cluster Group';OwnerNode='NODE2';State='Online'})
    }
}
function Get-TestPlan($Fixture) {
    New-SqlManiakClusterUpdatePlan -Observation $Fixture -Friday '2026-12-18' -AsOfUtc $now
}
function Assert-Blocked($Fixture,[string]$Reason) {
    $result=@(Get-TestPlan $Fixture)
    Assert-True ($result.Count -eq 2) "$Reason node preservation"
    Assert-True (@($result | Where-Object { $_.PlanStatus -ne 'Blocked' -or $_.Reason -ne $Reason -or $null -ne $_.WindowStartLocal }).Count -eq 0) $Reason
}
$p=@(Get-TestPlan (New-Fixture))
Assert-True ($p.Count -eq 2 -and $p[0].SqlActivity -eq 'Active' -and $p[1].SqlActivity -eq 'Passive') 'active/passive'
Assert-True ($p[0].WindowStartLocal -eq '2026-12-20T00:00:00.0000000+01:00' -and $p[0].WindowEndLocal -eq '2026-12-20T03:00:00.0000000+01:00' -and $p[0].DurationMinutes -eq 180) 'Sunday'
Assert-True ($p[1].WindowStartLocal -eq '2026-12-18T22:00:00.0000000+01:00' -and $p[1].WindowEndLocal -eq '2026-12-19T00:00:00.0000000+01:00' -and $p[1].DurationMinutes -eq 120) 'Friday crossing midnight'
Assert-True ($p[1].OtherOwnedGroups[0] -eq 'Cluster Group [Online]' -and $p[1].RequiresReview -and -not $p[1].ParallelExecutionAuthorized) 'other groups visible, no approval'
$f=New-Fixture
$f.Groups+=@([pscustomobject]@{Name='SQL Server (INST02)';State='Online';OwnerNode='NODE2'})
$f.Resources+=@([pscustomobject]@{Name='SQL Server (INST02)';ResourceType='SQL Server';OwnerGroup='SQL Server (INST02)';OwnerNode='NODE2';State='Online'})
$p=@(Get-TestPlan $f)
Assert-True (@($p | Where-Object { $_.SqlActivity -eq 'Active' -and $_.SameWindowNodeCount -eq 2 -and -not $_.ParallelExecutionAuthorized }).Count -eq 2) 'active-active overlap'
$f=New-Fixture;$f.CollectionStatus='Changed';Assert-Blocked $f 'OwnershipOrStateChanged'
$f=New-Fixture;$f.Nodes[1].State='Down';Assert-Blocked $f 'ClusterNodeNotUpOrInsufficientNodes'
$f=New-Fixture;$f.Groups[0].State='Offline';Assert-Blocked $f 'SqlRoleNotOnlineOrOwnershipUnconfirmed'
$f=New-Fixture;$f.Resources[0].State='Offline';Assert-Blocked $f 'SqlRoleNotOnlineOrOwnershipUnconfirmed'
$f=New-Fixture;$f.Resources[0].OwnerNode='NODE2';Assert-Blocked $f 'SqlRoleNotOnlineOrOwnershipUnconfirmed'
$f=New-Fixture;$f.Resources=@($f.Resources[1]);Assert-Blocked $f 'NoSqlFciResourceObserved'
$f=New-Fixture;$f.StartedUtc=$now.AddMinutes(-11);Assert-Blocked $f 'StaleOrInvalidObservation'
$f=New-Fixture;$f.ObservedUtc=$now.AddMinutes(1);Assert-Blocked $f 'StaleOrInvalidObservation'
$f=New-Fixture;$f.Nodes[1].Name='node1';Assert-Throws {Get-TestPlan $f} 'duplicate identity'
Assert-Throws {New-SqlManiakClusterUpdatePlan -Observation (New-Fixture) -Friday '2026-12-19' -AsOfUtc $now} 'reject Saturday'
$f=New-Fixture
$late=[datetimeoffset]'2026-12-18T21:30:00Z'
$f.StartedUtc=$late.AddMinutes(-2);$f.ObservedUtc=$late.AddMinutes(-1)
$p=@(New-SqlManiakClusterUpdatePlan -Observation $f -Friday '2026-12-18' -AsOfUtc $late)
Assert-True ($p[0].PlanStatus -eq 'Proposed' -and $p[1].Reason -eq 'WindowAlreadyStartedOrElapsed' -and $null -eq $p[1].WindowStartLocal) 'elapsed Friday'
$f=New-Fixture
$dst=[datetimeoffset]'2027-03-24T08:00:00Z'
$f.StartedUtc=$dst.AddMinutes(-2);$f.ObservedUtc=$dst.AddMinutes(-1)
$p=@(New-SqlManiakClusterUpdatePlan -Observation $f -Friday '2027-03-26' -AsOfUtc $dst)
Assert-True ($p[0].DurationMinutes -eq 120 -and $p[0].WindowEndLocal.EndsWith('+02:00')) 'DST transition real elapsed duration'
$tokens=$null;$errors=$null
$ast=[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'SQLManiak.Cluster.UpdatePlanner.psm1'),[ref]$tokens,[ref]$errors)
Assert-True ($errors.Count -eq 0) 'module AST'
$clusterCalls=@($ast.FindAll({param($n) $n -is [System.Management.Automation.Language.CommandAst]},$true) | ForEach-Object {$_.GetCommandName()} | Where-Object {$_ -like 'FailoverClusters\*'})
Assert-True ($clusterCalls.Count -eq 3 -and @($clusterCalls | Where-Object {$_ -notin 'FailoverClusters\Get-ClusterNode','FailoverClusters\Get-ClusterGroup','FailoverClusters\Get-ClusterResource'}).Count -eq 0) 'cluster provider allowlist'
Write-Output 'CUP-01: PASS (inert import, active/passive, midnight, overlap, fail-closed, freshness, elapsed window, DST, read-only provider AST; live integration NOT RUN)'
