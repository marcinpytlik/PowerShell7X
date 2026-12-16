Set-StrictMode -Version Latest

function Get-ClusterPlannerName {
    param([AllowNull()][object]$Value)
    if ($null -eq $Value) { return '' }
    if ($Value -is [string]) { return $Value }
    if ($null -ne $Value.PSObject.Properties['Name']) { return [string]$Value.Name }
    return [string]$Value
}

function Read-ClusterPlannerSample {
    param([string]$Cluster)
    $nodes=@(FailoverClusters\Get-ClusterNode -Cluster $Cluster -ErrorAction Stop | ForEach-Object {
        [pscustomobject][ordered]@{Name=[string]$_.Name;State=[string]$_.State}
    } | Sort-Object Name)
    $groups=@(FailoverClusters\Get-ClusterGroup -Cluster $Cluster -ErrorAction Stop | ForEach-Object {
        [pscustomobject][ordered]@{Name=[string]$_.Name;State=[string]$_.State;OwnerNode=(Get-ClusterPlannerName $_.OwnerNode)}
    } | Sort-Object Name)
    $resources=@(FailoverClusters\Get-ClusterResource -Cluster $Cluster -ErrorAction Stop | ForEach-Object {
        [pscustomobject][ordered]@{Name=[string]$_.Name;ResourceType=(Get-ClusterPlannerName $_.ResourceType);State=[string]$_.State
            OwnerGroup=(Get-ClusterPlannerName $_.OwnerGroup);OwnerNode=(Get-ClusterPlannerName $_.OwnerNode)}
    } | Sort-Object Name)
    [pscustomobject][ordered]@{Nodes=$nodes;Groups=$groups;Resources=$resources}
}

function Get-SqlManiakClusterObservation {
    <#
    .SYNOPSIS
    Reads two WSFC node/group/resource samples; does not change cluster state.
    .DESCRIPTION
    Requires explicit cluster name, Windows, authorized FailoverClusters module.
    Equal samples are evidence of observed stability only, not atomic snapshots.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9.-]{0,252}$')][string]$Cluster)
    if (-not $IsWindows) { throw 'Live WSFC collection requires Windows.' }
    $started=[datetimeoffset]::UtcNow
    try {
        Import-Module FailoverClusters -ErrorAction Stop
        $first=Read-ClusterPlannerSample -Cluster $Cluster
        $second=Read-ClusterPlannerSample -Cluster $Cluster
        $status=if ((ConvertTo-Json -InputObject $first -Depth 8 -Compress) -ceq (ConvertTo-Json -InputObject $second -Depth 8 -Compress)) {'Stable'} else {'Changed'}
        [pscustomobject]@{SchemaVersion=1;Cluster=$Cluster;StartedUtc=$started;ObservedUtc=[datetimeoffset]::UtcNow;CollectionStatus=$status
            Nodes=$second.Nodes;Groups=$second.Groups;Resources=$second.Resources}
    } catch { throw 'WSFC collection failed; no plan. Verify cluster access and FailoverClusters compatibility.' }
}

function Assert-ClusterPlannerRows {
    param([object]$Rows,[string[]]$Fields,[string]$Label)
    if ($Rows -isnot [array]) { throw "Invalid $Label array." }
    $names=[System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($row in $Rows) {
        if ($null -eq $row) { throw "Null $Label row." }
        foreach ($field in $Fields) {
            if ($null -eq $row.PSObject.Properties[$field] -or $row.$field -isnot [string]) { throw "Invalid $Label property: $field." }
            if ($field -in 'Name','State','ResourceType' -and [string]::IsNullOrWhiteSpace($row.$field)) { throw "Empty $Label property: $field." }
        }
        if (-not $names.Add($row.Name)) { throw "Duplicate $Label name." }
    }
}

function Get-ClusterPlannerInstant {
    param([datetime]$Wall,[TimeZoneInfo]$Zone)
    $wallTime=[datetime]::SpecifyKind($Wall,[DateTimeKind]::Unspecified)
    if ($Zone.IsInvalidTime($wallTime) -or $Zone.IsAmbiguousTime($wallTime)) { throw 'Window endpoint is invalid or ambiguous in the requested time zone.' }
    [datetimeoffset]::new($wallTime,$Zone.GetUtcOffset($wallTime))
}

function New-SqlManiakClusterUpdatePlan {
    <#
    .SYNOPSIS
    Proposes Friday 22:00-Saturday 00:00 for passive SQL FCI nodes,
    Sunday 00:00-03:00 for active nodes. No execution or approval.
    .DESCRIPTION
    Requires a Friday date (yyyy-MM-dd), fresh complete observations and an explicit time zone.
    Uses all resources with exact type SQL Server. Other clustered workloads are reported separately.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,ValueFromPipeline)][psobject]$Observation,
        [Parameter(Mandatory)][ValidatePattern('^\d{4}-\d{2}-\d{2}$')][string]$Friday,
        [ValidateNotNullOrEmpty()][string]$TimeZoneId='Europe/Warsaw',
        [datetimeoffset]$AsOfUtc=[datetimeoffset]::UtcNow,
        [ValidateRange(1,60)][int]$MaxAgeMinutes=10
    )
    begin {
        $date=[datetime]::MinValue
        if (-not [datetime]::TryParseExact($Friday,'yyyy-MM-dd',[Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::None,[ref]$date) -or $date.DayOfWeek -ne [DayOfWeek]::Friday) { throw 'Friday must be a valid Friday date (yyyy-MM-dd).' }
        $zone=[TimeZoneInfo]::FindSystemTimeZoneById($TimeZoneId)
        $friStart=Get-ClusterPlannerInstant -Wall ($date.AddHours(22)) -Zone $zone
        $friEnd=Get-ClusterPlannerInstant -Wall ($date.AddDays(1)) -Zone $zone
        $sunStart=Get-ClusterPlannerInstant -Wall ($date.AddDays(2)) -Zone $zone
        $sunEnd=Get-ClusterPlannerInstant -Wall ($date.AddDays(2).AddHours(3)) -Zone $zone
    }
    process {
        if ($Observation.SchemaVersion -isnot [int] -or $Observation.SchemaVersion -ne 1 -or
            $Observation.Cluster -isnot [string] -or [string]::IsNullOrWhiteSpace($Observation.Cluster) -or
            $Observation.StartedUtc -isnot [datetimeoffset] -or $Observation.ObservedUtc -isnot [datetimeoffset] -or
            $Observation.CollectionStatus -cnotin 'Stable','Changed') { throw 'Invalid observation envelope.' }
        Assert-ClusterPlannerRows -Rows $Observation.Nodes -Fields @('Name','State') -Label Node
        Assert-ClusterPlannerRows -Rows $Observation.Groups -Fields @('Name','State','OwnerNode') -Label Group
        Assert-ClusterPlannerRows -Rows $Observation.Resources -Fields @('Name','State','ResourceType','OwnerGroup','OwnerNode') -Label Resource
        if ($Observation.Nodes.Count -eq 0) { throw 'No observed nodes; no plan.' }
        $reason=''
        $sql=@($Observation.Resources | Where-Object ResourceType -eq 'SQL Server')
        $sqlGroups=@($sql | ForEach-Object OwnerGroup | Sort-Object -Unique)
        if ($Observation.CollectionStatus -ne 'Stable') { $reason='OwnershipOrStateChanged' }
        elseif ($Observation.StartedUtc -gt $Observation.ObservedUtc -or $Observation.ObservedUtc -gt $AsOfUtc -or $Observation.StartedUtc -lt $AsOfUtc.AddMinutes(-$MaxAgeMinutes)) { $reason='StaleOrInvalidObservation' }
        elseif ($Observation.Nodes.Count -lt 2 -or @($Observation.Nodes | Where-Object State -ne Up).Count -gt 0) { $reason='ClusterNodeNotUpOrInsufficientNodes' }
        elseif ($sql.Count -eq 0) { $reason='NoSqlFciResourceObserved' }
        else {
            foreach ($resource in $sql) {
                $group=@($Observation.Groups | Where-Object Name -eq $resource.OwnerGroup)
                $owner=@($Observation.Nodes | Where-Object Name -eq $resource.OwnerNode)
                if ($resource.State -ne 'Online' -or $group.Count -ne 1 -or $owner.Count -ne 1 -or
                    $group[0].State -ne 'Online' -or $group[0].OwnerNode -ine $resource.OwnerNode) {
                    $reason='SqlRoleNotOnlineOrOwnershipUnconfirmed';break
                }
            }
        }
        $activeNodes=@($sql | ForEach-Object OwnerNode | Sort-Object -Unique)
        foreach ($node in ($Observation.Nodes | Sort-Object Name)) {
            $owned=@($sql | Where-Object OwnerNode -eq $node.Name | ForEach-Object OwnerGroup | Sort-Object -Unique)
            $other=@($Observation.Groups | Where-Object { $_.OwnerNode -ieq $node.Name -and $_.Name -notin $sqlGroups } | ForEach-Object { "$($_.Name) [$($_.State)]" } | Sort-Object)
            $activity='Unknown';$status='Blocked';$rowReason=$reason;$start=$null;$end=$null;$message='Nie wyznaczono okna - wymagana weryfikacja.'
            $sameWindowCount=$null
            if (-not $reason) {
                if ($owned.Count -gt 0) {
                    $activity='Active';$start=$sunStart;$end=$sunEnd;$sameWindowCount=$activeNodes.Count
                    $message='Proponowana aktualizacja: niedziela 00:00-03:00.'
                } else {
                    $activity='Passive';$start=$friStart;$end=$friEnd;$sameWindowCount=$Observation.Nodes.Count-$activeNodes.Count
                    $message='Proponowana aktualizacja: piatek 22:00-sobota 00:00.'
                }
                if ($start -le $AsOfUtc) {
                    $rowReason='WindowAlreadyStartedOrElapsed';$start=$null;$end=$null
                    $message='Okno juz sie rozpoczelo lub minelo - wybierz kolejny termin.'
                } else { $status='Proposed';$rowReason='SqlFciOwnershipObserved' }
            }
            [pscustomobject][ordered]@{
                Cluster=$Observation.Cluster;Node=$node.Name;NodeState=$node.State;SqlActivity=$activity
                SqlRoles=$owned;OtherOwnedGroups=$other;PlanStatus=$status;Reason=$rowReason;Friday=$Friday;TimeZoneId=$zone.Id
                WindowStartLocal=$(if ($null -ne $start) {$start.ToString('o')} else {$null})
                WindowEndLocal=$(if ($null -ne $end) {$end.ToString('o')} else {$null})
                WindowStartUtc=$(if ($null -ne $start) {$start.UtcDateTime.ToString('o')} else {$null})
                WindowEndUtc=$(if ($null -ne $end) {$end.UtcDateTime.ToString('o')} else {$null})
                DurationMinutes=$(if ($null -ne $start) {($end-$start).TotalMinutes} else {$null})
                SameWindowNodeCount=$sameWindowCount;ParallelExecutionAuthorized=$false;RequiresReview=$true
                ObservedUtc=$Observation.ObservedUtc.ToString('o');EvaluatedUtc=$AsOfUtc.ToString('o');Message=$message
            }
        }
    }
}
. (Join-Path $PSScriptRoot 'Private/Schedule.ps1')
. (Join-Path $PSScriptRoot 'Private/Evidence.ps1')
. (Join-Path $PSScriptRoot 'Private/Reporting.ps1')
Export-ModuleMember -Function Get-SqlManiakClusterObservation,New-SqlManiakClusterUpdatePlan,Get-SqlManiakClusterUpdateSchedule,Get-SqlManiakClusterSafetyObservation,Test-SqlManiakClusterSafetyEvidence,Add-SqlManiakClusterWindowsEvidence,Compare-SqlManiakClusterUpdateSchedule,Export-SqlManiakClusterUpdateSchedule
