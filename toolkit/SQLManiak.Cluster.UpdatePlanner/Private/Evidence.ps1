function Get-SqlManiakClusterSafetyObservation {
    <#
    .SYNOPSIS
    Reads quorum configuration and SQL engine resource possible owners.
    .DESCRIPTION
    Not proof of quorum health, role eligibility or availability during maintenance.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][psobject]$Observation)
    if (-not $IsWindows) {throw 'Live WSFC collection requires Windows.'}
    if ($Observation.SchemaVersion -ne 1 -or $Observation.Cluster -notmatch '^[A-Za-z0-9][A-Za-z0-9.-]{0,252}$' -or
        $Observation.CollectionStatus -ne 'Stable') {throw 'Stable authorized cluster observation required.'}
    Assert-ClusterPlannerRows -Rows $Observation.Resources -Fields @('Name','State','ResourceType','OwnerGroup','OwnerNode') -Label Resource
    Import-Module FailoverClusters -ErrorAction Stop
    $cluster=$Observation.Cluster
    $start=[datetimeoffset]::UtcNow
    $quorumStatus='Unknown';$quorumType=$null;$quorumResource=$null
    try {
        $q=@(FailoverClusters\Get-ClusterQuorum -Cluster $cluster -ErrorAction Stop)
        if ($q.Count -eq 1 -and $null -ne $q[0].PSObject.Properties['QuorumType'] -and -not [string]::IsNullOrWhiteSpace([string]$q[0].QuorumType)) {
            $quorumType=[string]$q[0].QuorumType
            if ($null -ne $q[0].PSObject.Properties['QuorumResource']) {$quorumResource=Get-ClusterPlannerName $q[0].QuorumResource}
            $quorumStatus='Observed'
        }
    } catch { $quorumStatus='Error' }
    $owners=@(foreach ($resource in @($Observation.Resources | Where-Object ResourceType -eq 'SQL Server')) {
        $status='Unknown';$possible=@()
        try {
            $answer=@(FailoverClusters\Get-ClusterOwnerNode -Cluster $cluster -Resource $resource.Name -ErrorAction Stop)
            if ($answer.Count -eq 1 -and $null -ne $answer[0].PSObject.Properties['OwnerNodes']) {
                $possible=@($answer[0].OwnerNodes | ForEach-Object {Get-ClusterPlannerName $_} | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Sort-Object -Unique)
                if ($possible.Count -gt 0) {$status='Observed'}
            }
        } catch {$status='Error'}
        [pscustomobject]@{Resource=$resource.Name;Status=$status;PossibleOwners=$possible}
    })
    [pscustomobject]@{SchemaVersion=1;Cluster=$cluster;StartedUtc=$start;ObservedUtc=[datetimeoffset]::UtcNow;QuorumStatus=$quorumStatus;QuorumType=$quorumType;QuorumResource=$quorumResource;EngineOwners=$owners}
}

function Test-SqlManiakClusterSafetyEvidence {
    <#
    .SYNOPSIS
    Offline check of quorum configuration coverage and SQL engine owner candidates.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][psobject]$Observation,[Parameter(Mandatory)][psobject]$SafetyObservation,
        [datetimeoffset]$AsOfUtc=[datetimeoffset]::UtcNow,[ValidateRange(1,60)][int]$MaxAgeMinutes=10)
    if ($Observation.SchemaVersion -ne 1 -or $SafetyObservation.SchemaVersion -ne 1 -or $Observation.Cluster -ine $SafetyObservation.Cluster) {throw 'Safety observation identity mismatch.'}
    Assert-ClusterPlannerRows -Rows $Observation.Nodes -Fields @('Name','State') -Label Node
    Assert-ClusterPlannerRows -Rows $Observation.Resources -Fields @('Name','State','ResourceType','OwnerGroup','OwnerNode') -Label Resource
    $fresh=$true
    foreach ($o in @($Observation,$SafetyObservation)) {
        if ($o.StartedUtc -isnot [datetimeoffset] -or $o.ObservedUtc -isnot [datetimeoffset] -or
            $o.StartedUtc -gt $o.ObservedUtc -or $o.StartedUtc -lt $AsOfUtc.AddMinutes(-$MaxAgeMinutes) -or $o.ObservedUtc -gt $AsOfUtc) {$fresh=$false}
    }
    $usable=$fresh -and $Observation.CollectionStatus -eq 'Stable' -and @($Observation.Nodes | Where-Object State -ne Up).Count -eq 0
    $quorum=if ($usable -and $SafetyObservation.QuorumStatus -eq 'Observed' -and -not [string]::IsNullOrWhiteSpace($SafetyObservation.QuorumType)) {'ConfigurationObserved'} else {'Unknown'}
    Assert-ClusterPlannerRows -Rows $Observation.Groups -Fields @('Name','State','OwnerNode') -Label Group
    $sql=@($Observation.Resources | Where-Object ResourceType -eq 'SQL Server')
    foreach ($resource in $sql) {
        $group=@($Observation.Groups | Where-Object Name -eq $resource.OwnerGroup)
        $owner=@($Observation.Nodes | Where-Object Name -eq $resource.OwnerNode)
        if ($group.Count -ne 1 -or $owner.Count -ne 1 -or $group[0].State -ne 'Online' -or $group[0].OwnerNode -ine $resource.OwnerNode) {$usable=$false;break}
    }
    foreach ($node in $Observation.Nodes) {
        $candidateStatus='Unknown';$otherNodes=@()
        $owned=@($sql | Where-Object OwnerNode -eq $node.Name)
        if ($usable -and $sql.Count -gt 0 -and @($sql | Where-Object State -ne Online).Count -eq 0) {
            if ($owned.Count -eq 0) {$candidateStatus='NoOwnedSqlEngineObserved'}
            else {
                $allKnown=$true
                $otherNodes=@($Observation.Nodes | Where-Object {$_.State -eq 'Up' -and $_.Name -ine $node.Name} | ForEach-Object Name)
                foreach ($resource in $owned) {
                    $r=@($SafetyObservation.EngineOwners | Where-Object Resource -eq $resource.Name)
                    if ($r.Count -ne 1 -or $r[0].Status -ne 'Observed' -or $r[0].PossibleOwners -isnot [array] -or $node.Name -notin $r[0].PossibleOwners) {$allKnown=$false;break}
                    $otherNodes=@($otherNodes | Where-Object {$_ -in $r[0].PossibleOwners})
                }
                if ($allKnown) {$candidateStatus=if ($otherNodes.Count -gt 0) {'OtherEngineOwnerCandidateObserved'} else {'NoCommonEngineOwnerCandidateObserved'}}
                else {$otherNodes=@()}
            }
        }
        [pscustomobject]@{Cluster=$Observation.Cluster;Node=$node.Name;QuorumEvidence=$quorum;QuorumType=$(if ($quorum -eq 'ConfigurationObserved') {$SafetyObservation.QuorumType} else {$null})
            EngineOwnerEvidence=$candidateStatus;Candidates=$otherNodes;QuorumHealth='NotAssessed';FailoverReadiness='NotAssessed';RequiresReview=$true;ExecutionAuthorized=$false}
    }
}

function Get-ClusterPlannerProperty {
    param([AllowNull()][object]$Item,[string]$Name)
    if ($null -ne $Item -and $null -ne $Item.PSObject.Properties[$Name]) { return $Item.PSObject.Properties[$Name].Value }
}

function Add-SqlManiakClusterWindowsEvidence {
    <#
    .SYNOPSIS
    Enriches a schedule from supplied Windows.UpdateAudit inventory, without live reads.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][psobject]$Schedule,[Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Inventory,
        [datetimeoffset]$AsOfUtc=[datetimeoffset]::UtcNow,[ValidateRange(1,168)][int]$MaxAgeHours=24)
    Assert-ClusterPlannerSchedule -Schedule $Schedule
    $output=@(foreach ($row in $Schedule.Plan) {
        $copy=$row.PSObject.Copy()
        $status='Unknown';$reason='NoUniquePhysicalNameMatch';$build=$null;$reboot=$null
        $sameNodes=@($Schedule.Plan | Where-Object Node -eq $row.Node)
        $matches=@($Inventory | Where-Object { (Get-ClusterPlannerProperty $_ 'ComputerName') -ieq $row.Node })
        if ($sameNodes.Count -eq 1 -and $matches.Count -eq 1) {
            $item=$matches[0]
            $reason='IncompleteOrStaleSystemState'
            $requested=Get-ClusterPlannerProperty $item 'RequestedComputerName'
            $fresh=$false
            try {
                $started=[datetimeoffset](Get-ClusterPlannerProperty $item 'StartedUtc')
                $ended=[datetimeoffset](Get-ClusterPlannerProperty $item 'CompletedUtc')
                $fresh=$started -le $ended -and $started -ge $AsOfUtc.AddHours(-$MaxAgeHours) -and $ended -le $AsOfUtc
            } catch {}
            if ($fresh -and ($null -eq $requested -or $requested -ieq $row.Node) -and (Get-ClusterPlannerProperty $item 'SchemaVersion') -eq 1) {
                $sources=@((Get-ClusterPlannerProperty $item 'Sources') | Where-Object Source -eq SystemState)
                if ($sources.Count -eq 1 -and $sources[0].Status -in 'Observed','Partial' -and @($sources[0].Records).Count -eq 1) {
                    $record=$sources[0].Records[0]
                    if ((Get-ClusterPlannerProperty $record 'BuildStatus') -eq 'Observed' -and (Get-ClusterPlannerProperty $record 'FullBuild') -match '^\d+\.\d+$') {$build=Get-ClusterPlannerProperty $record 'FullBuild'}
                    $signal=Get-ClusterPlannerProperty $record 'RebootAssessment'
                    if ($signal -in 'SignalObserved','NoSelectedSignalObserved') {$reboot=$signal}
                    if ($null -ne $build -or $null -ne $reboot) {$status=if ($null -ne $build -and $null -ne $reboot) {'Observed'} else {'Partial'};$reason='SuppliedWindowsEvidenceOnly'}
                }
            }
        }
        $copy | Add-Member -NotePropertyMembers @{WindowsEvidenceStatus=$status;WindowsEvidenceReason=$reason;WindowsFullBuild=$build;WindowsRebootAssessment=$reboot;WindowsCompliance='NotAssessed'} -Force
        $copy
    })
    $result=$Schedule.PSObject.Copy()
    $result.Plan=$output
    $result
}
