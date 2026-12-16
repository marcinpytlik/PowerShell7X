function Assert-ClusterPlannerScheduleDate {
    param([string]$Friday,[string]$TimeZoneId)
    $date=[datetime]::MinValue
    if (-not [datetime]::TryParseExact($Friday,'yyyy-MM-dd',[Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::None,[ref]$date) -or $date.DayOfWeek -ne [DayOfWeek]::Friday) { throw 'Friday must be a valid Friday date.' }
    $zone=[TimeZoneInfo]::FindSystemTimeZoneById($TimeZoneId)
    foreach ($wall in @($date.AddHours(22),$date.AddDays(1),$date.AddDays(2),$date.AddDays(2).AddHours(3))) {
        Get-ClusterPlannerInstant -Wall $wall -Zone $zone | Out-Null
    }
}

function Get-SqlManiakClusterUpdateSchedule {
    <#
    .SYNOPSIS
    Creates a consolidated advisory schedule; preserves failed clusters.
    .DESCRIPTION
    Observation mode performs no live reads. ClusterName mode collects sequentially.
    #>
    [CmdletBinding(DefaultParameterSetName='Observed')]
    param(
        [Parameter(Mandatory,ParameterSetName='Live')][ValidateCount(1,64)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9.-]{0,252}$')][string[]]$ClusterName,
        [Parameter(Mandatory,ParameterSetName='Observed')][ValidateCount(1,64)][psobject[]]$Observation,
        [Parameter(Mandatory)][string]$Friday,
        [string]$TimeZoneId='Europe/Warsaw',
        [Parameter(ParameterSetName='Observed')][datetimeoffset]$AsOfUtc=[datetimeoffset]::UtcNow,
        [ValidateRange(1,60)][int]$MaxAgeMinutes=10
    )
    Assert-ClusterPlannerScheduleDate -Friday $Friday -TimeZoneId $TimeZoneId
    $live=$PSCmdlet.ParameterSetName -eq 'Live'
    $targets=@(if ($live) {@($ClusterName)} else {@($Observation | ForEach-Object {
        if ($null -eq $_ -or $null -eq $_.PSObject.Properties['Cluster'] -or $_.Cluster -isnot [string] -or [string]::IsNullOrWhiteSpace($_.Cluster)) {throw 'Missing cluster identity.'}
        $_.Cluster
    })})
    $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($target in $targets) {if (-not $seen.Add($target)) {throw 'Duplicate cluster target.'}}
    $results=[Collections.Generic.List[object]]::new()
    $rows=[Collections.Generic.List[object]]::new()
    for ($i=0;$i -lt $targets.Count;$i++) {
        $target=$targets[$i];$obs=$null;$plan=@();$status='Error';$reason='CollectionFailed'
        try {
            if ($live) {
                $obs=Get-SqlManiakClusterObservation -Cluster $target
                $evaluation=[datetimeoffset]::UtcNow
            } else {$obs=$Observation[$i];$evaluation=$AsOfUtc}
            if ($obs.Cluster -ine $target) {throw 'Cluster identity mismatch.'}
            $reason='InvalidObservation'
            $plan=@(New-SqlManiakClusterUpdatePlan -Observation $obs -Friday $Friday -TimeZoneId $TimeZoneId -AsOfUtc $evaluation -MaxAgeMinutes $MaxAgeMinutes)
            $proposed=@($plan | Where-Object PlanStatus -eq Proposed).Count
            $status=if ($proposed -eq $plan.Count) {'Proposed'} elseif ($proposed -eq 0) {'Blocked'} else {'Partial'}
            $reason=if ($status -eq 'Proposed') {'AdvisoryOnly'} else {'OneOrMoreNodesBlocked'}
            foreach ($row in $plan) {$rows.Add($row)}
        } catch { if (-not $live -or $null -ne $obs) {$reason='InvalidObservation'} }
        $results.Add([pscustomobject]@{Cluster=$target;Status=$status;Reason=$reason;NodeCount=$plan.Count})
    }
    # Count identical windows across clusters; no authorization of concurrency.
    foreach ($row in $rows) {
        $count=if ($row.PlanStatus -eq 'Proposed') {@($rows | Where-Object {$_.PlanStatus -eq 'Proposed' -and $_.WindowStartUtc -eq $row.WindowStartUtc -and $_.WindowEndUtc -eq $row.WindowEndUtc}).Count} else {$null}
        $row | Add-Member -NotePropertyName PortfolioSameWindowNodeCount -NotePropertyValue $count
    }
    [pscustomobject]@{SchemaVersion=1;Friday=$Friday;TimeZoneId=$TimeZoneId;GeneratedUtc=$(if ($live) {[datetimeoffset]::UtcNow.ToString('o')} else {$AsOfUtc.ToString('o')})
        ClusterResults=$results.ToArray();Plan=$rows.ToArray();RequiresReview=$true;ParallelExecutionAuthorized=$false}
}

function Compare-SqlManiakClusterUpdateSchedule {
    <#
    .SYNOPSIS
    Compares two supplied schedules, never approves execution.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][psobject]$Before,[Parameter(Mandatory)][psobject]$After)
    Assert-ClusterPlannerSchedule -Schedule $Before
    Assert-ClusterPlannerSchedule -Schedule $After
    if ($Before.Friday -cne $After.Friday -or $Before.TimeZoneId -cne $After.TimeZoneId) {throw 'Schedule scope or time zone changed; create a new plan.'}
    if ([datetimeoffset]$After.GeneratedUtc -lt [datetimeoffset]$Before.GeneratedUtc) {throw 'Schedule observation order reversed.'}
    $left=@{};$right=@{}
    foreach ($row in $Before.Plan) {$left[($row.Cluster+'|'+$row.Node)]=$row}
    foreach ($row in $After.Plan) {$right[($row.Cluster+'|'+$row.Node)]=$row}
    foreach ($key in @(@($left.Keys)+@($right.Keys) | Sort-Object -Unique)) {
        $a=$left[$key];$b=$right[$key]
        $status='Unknown';$reason='MissingOrBlockedNode'
        if ($null -ne $a -and $null -ne $b -and $a.PlanStatus -eq 'Proposed' -and $b.PlanStatus -eq 'Proposed') {
            $fields='NodeState','SqlActivity','WindowStartUtc','WindowEndUtc','SqlRoles','OtherOwnedGroups'
            $different=$false
            foreach ($field in $fields) {
                if ((ConvertTo-Json -InputObject $a.$field -Compress -Depth 4) -cne (ConvertTo-Json -InputObject $b.$field -Compress -Depth 4)) {$different=$true;break}
            }
            $status=if ($different) {'Changed'} else {'UnchangedObserved'}
            $reason=if ($different) {'OwnershipOrWindowChanged'} else {'ComparedFieldsEqual'}
        }
        $row=if ($null -ne $b) {$b} else {$a}
        [pscustomobject]@{Cluster=$row.Cluster;Node=$row.Node;ComparisonStatus=$status;Reason=$reason;RequiresReview=$true;ExecutionAuthorized=$false}
    }
    foreach ($cluster in @(@($Before.ClusterResults.Cluster)+@($After.ClusterResults.Cluster) | Sort-Object -Unique)) {
        $a=@($Before.ClusterResults | Where-Object Cluster -eq $cluster)
        $b=@($After.ClusterResults | Where-Object Cluster -eq $cluster)
        if ($a.Count -ne 1 -or $b.Count -ne 1 -or $a[0].Status -ne 'Proposed' -or $b[0].Status -ne 'Proposed') {
            [pscustomobject]@{Cluster=$cluster;Node=$null;ComparisonStatus='Unknown';Reason='IncompleteClusterSchedule';RequiresReview=$true;ExecutionAuthorized=$false}
        }
    }
}

function Assert-ClusterPlannerSchedule {
    param([psobject]$Schedule)
    if ($Schedule.SchemaVersion -ne 1 -or $Schedule.RequiresReview -ne $true -or $Schedule.ParallelExecutionAuthorized -ne $false -or
        $Schedule.Plan -isnot [array] -or $Schedule.ClusterResults -isnot [array] -or $Schedule.ClusterResults.Count -eq 0) {throw 'Invalid advisory schedule.'}
    Assert-ClusterPlannerScheduleDate -Friday $Schedule.Friday -TimeZoneId $Schedule.TimeZoneId
    [void][datetimeoffset]$Schedule.GeneratedUtc
    $clusters=@{};$nodes=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($r in $Schedule.ClusterResults) {
        if ([string]::IsNullOrWhiteSpace($r.Cluster) -or $r.Cluster.Contains('|') -or $clusters.ContainsKey($r.Cluster) -or $r.Status -notin 'Proposed','Blocked','Partial','Error') {throw 'Invalid cluster summary.'}
        $clusters[$r.Cluster]=$r
    }
    foreach ($r in $Schedule.Plan) {
        if ([string]::IsNullOrWhiteSpace($r.Node) -or $r.Node.Contains('|') -or -not $clusters.ContainsKey($r.Cluster) -or
            -not $nodes.Add($r.Cluster+'|'+$r.Node) -or $r.RequiresReview -ne $true -or $r.ParallelExecutionAuthorized -ne $false -or
            $r.PlanStatus -notin 'Proposed','Blocked') {throw 'Invalid node proposal.'}
    }
    foreach ($c in $Schedule.ClusterResults) {
        $actual=@($Schedule.Plan | Where-Object Cluster -eq $c.Cluster)
        $proposed=@($actual | Where-Object PlanStatus -eq Proposed).Count
        if ($actual.Count -ne $c.NodeCount -or
            ($c.Status -eq 'Error' -and $actual.Count -ne 0) -or
            ($c.Status -eq 'Proposed' -and ($actual.Count -eq 0 -or $proposed -ne $actual.Count)) -or
            ($c.Status -eq 'Blocked' -and ($actual.Count -eq 0 -or $proposed -ne 0)) -or
            ($c.Status -eq 'Partial' -and ($proposed -eq 0 -or $proposed -eq $actual.Count))) {throw 'Inconsistent cluster summary.'}
    }
}
