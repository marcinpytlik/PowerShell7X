function ConvertTo-SqlAuditUtc {
    param([AllowNull()][object]$Value)
    if ($Value -is [datetimeoffset]) {return $Value.ToUniversalTime()}
    if ($Value -is [datetime] -and $Value.Kind -ne [DateTimeKind]::Unspecified) {return ([datetimeoffset]$Value)}
    if ($Value -isnot [string] -or $Value -notmatch '(Z|[+-]\d{2}:\d{2})$') {throw 'Expected timestamp with UTC offset.'}
    [datetimeoffset]::Parse($Value,[Globalization.CultureInfo]::InvariantCulture).ToUniversalTime()
}
function Test-SqlAuditFresh {
    param([object]$Item,[datetimeoffset]$AsOfUtc,[int]$MaxAgeHours)
    try {$time=ConvertTo-SqlAuditUtc (Get-SqlAuditProperty $Item 'ObservedUtc');return ($time -le $AsOfUtc -and $time -ge $AsOfUtc.AddHours(-$MaxAgeHours))}
    catch {return $false}
}
function Resolve-SqlManiakSqlServerBuild {
    <#
    .SYNOPSIS
    Exact lookup in an operator-supplied catalog, not an online update search.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Build,[Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Catalog)
    if (-not (Test-SqlAuditBuild $Build)) {throw 'Invalid SQL build.'}
    $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($row in $Catalog) {
        $v=Get-SqlAuditText $row 'Build'
        if (-not (Test-SqlAuditBuild $v) -or -not $seen.Add($v) -or -not (Get-SqlAuditText $row 'Label')) {throw 'Invalid or duplicate catalog build.'}
    }
    $m=@($Catalog | Where-Object Build -CEQ $Build)
    [pscustomobject]@{Build=$Build;CatalogStatus=$(if ($m.Count -eq 1) {'ExactMatch'} else {'Unknown'});Label=$(if ($m.Count -eq 1) {Get-SqlAuditText $m[0] 'Label'} else {$null});KB=$(if ($m.Count -eq 1) {Get-SqlAuditText $m[0] 'KB'} else {$null});LatestStatus='NotAssessed'}
}
function Assert-SqlAuditBaseline {
    param([object]$Baseline)
    if ((Get-SqlAuditProperty $Baseline 'SchemaVersion') -ne 1 -or -not (Get-SqlAuditText $Baseline 'BaselineId') -or -not (Get-SqlAuditText $Baseline 'ApprovedBy') -or
        $null -eq $Baseline.PSObject.Properties['Targets'] -or $Baseline.Targets -isnot [array] -or $Baseline.Targets.Count -eq 0) {throw 'Invalid baseline header.'}
    $from=ConvertTo-SqlAuditUtc $Baseline.ValidFromUtc;$until=ConvertTo-SqlAuditUtc $Baseline.ValidUntilUtc
    if ($from -ge $until -or ($Baseline.MaxAgeHours -isnot [int] -and $Baseline.MaxAgeHours -isnot [long]) -or $Baseline.MaxAgeHours -lt 1 -or $Baseline.MaxAgeHours -gt 168) {throw 'Invalid baseline validity/freshness.'}
    $names=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($target in $Baseline.Targets) {
        $requested=Get-SqlAuditText $target 'RequestedInstance'
        Assert-SqlAuditEndpoint $requested
        if (-not $names.Add($requested) -or -not (Get-SqlAuditText $target 'ServerName') -or
            $null -eq $target.PSObject.Properties['ApprovedBuilds'] -or $target.ApprovedBuilds -isnot [array] -or $target.ApprovedBuilds.Count -eq 0) {throw 'Invalid or duplicate baseline scope.'}
        $builds=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($build in $target.ApprovedBuilds) {if (-not (Test-SqlAuditBuild $build) -or -not $builds.Add($build)) {throw 'Invalid or duplicate approved build.'}}
    }
}
function Import-SqlManiakSqlServerBaseline {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path)
    $full=Resolve-SqlAuditPath -Path $Path -Extension '.json'
    $baseline=ConvertFrom-SqlAuditJson (Read-SqlAuditText -Path $full -MaxBytes 1MB)
    Assert-SqlAuditBaseline $baseline
    $baseline
}
function Test-SqlManiakSqlServerCompliance {
    <#
    .SYNOPSIS
    Exact approved-build allowlist per endpoint and observed server identity.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Inventory,[Parameter(Mandatory)][psobject]$Baseline,[datetimeoffset]$AsOfUtc=[datetimeoffset]::UtcNow)
    Assert-SqlAuditBaseline $Baseline
    $valid=$AsOfUtc -ge (ConvertTo-SqlAuditUtc $Baseline.ValidFromUtc) -and $AsOfUtc -lt (ConvertTo-SqlAuditUtc $Baseline.ValidUntilUtc)
    foreach ($target in $Baseline.Targets) {
        $status='Unknown';$reason='NoUniqueObservedTarget';$build=$null
        $items=@($Inventory | Where-Object {(Get-SqlAuditText $_ 'RequestedInstance') -ieq $target.RequestedInstance})
        if (-not $valid) {$reason='BaselineNotValidAtEvaluation'}
        elseif ($items.Count -eq 1) {
            $i=$items[0];$build=Get-SqlAuditText $i 'ProductVersion'
            if ((Get-SqlAuditProperty $i 'SchemaVersion') -ne 1 -or (Get-SqlAuditText $i 'Status') -ne 'Observed' -or
                (Get-SqlAuditText $i 'ServerName') -ine $target.ServerName -or -not (Test-SqlAuditBuild $build)) {$reason='IdentityOrBuildUnconfirmed'}
            elseif (-not (Test-SqlAuditFresh -Item $i -AsOfUtc $AsOfUtc -MaxAgeHours $Baseline.MaxAgeHours)) {$reason='ObservationStaleOrInvalid'}
            elseif ($build -cin $target.ApprovedBuilds) {$status='Compliant';$reason='ExactApprovedBuild'}
            else {$status='NonCompliant';$reason='BuildNotInExplicitAllowlist'}
        }
        [pscustomobject]@{Target=$target.RequestedInstance;ExpectedServerName=$target.ServerName;ObservedBuild=$build;ApprovedBuilds=$target.ApprovedBuilds;BaselineId=$Baseline.BaselineId;ComplianceStatus=$status;Reason=$reason;EvaluatedUtc=$AsOfUtc.ToString('o')}
    }
    foreach ($item in $Inventory) {
        $target=Get-SqlAuditText $item 'RequestedInstance'
        if ($target -and $target -notin $Baseline.Targets.RequestedInstance) {
            [pscustomobject]@{Target=$target;ExpectedServerName=$null;ObservedBuild=(Get-SqlAuditText $item 'ProductVersion');ApprovedBuilds=@();BaselineId=$Baseline.BaselineId;ComplianceStatus='Unknown';Reason='OutsideBaselineScope';EvaluatedUtc=$AsOfUtc.ToString('o')}
        }
    }
}
function Get-SqlAuditRegistryEvidence {
    param([object[]]$Components,[string]$Node,[string]$InstanceName,[datetimeoffset]$AsOfUtc,[int]$MaxAgeHours)
    $items=@($Components | Where-Object {(Get-SqlAuditText $_ 'ComputerName') -ieq $Node})
    if ($items.Count -ne 1) {return [pscustomobject]@{Build=$null;Reason='MissingOrAmbiguousPhysicalNode'}}
    $item=$items[0]
    if ((Get-SqlAuditProperty $item 'SchemaVersion') -ne 1 -or (Get-SqlAuditText $item 'EvidenceKind') -ne 'LocalRegistry' -or -not (Test-SqlAuditFresh -Item $item -AsOfUtc $AsOfUtc -MaxAgeHours $MaxAgeHours)) {return [pscustomobject]@{Build=$null;Reason='StaleOrInvalidRegistryEvidence'}}
    $sources=@((Get-SqlAuditProperty $item 'Sources') | Where-Object Source -eq SQL)
    if ($sources.Count -ne 1 -or $sources[0].Status -notin 'Observed','Partial') {return [pscustomobject]@{Build=$null;Reason='RegistrySourceUnavailable'}}
    $rows=@($sources[0].Records | Where-Object {$_.InstanceName -ieq $InstanceName -and $_.Component -eq 'SQL'})
    if ($rows.Count -ne 1 -or $rows[0].Status -ne 'Observed' -or -not (Test-SqlAuditBuild $rows[0].RegistryPatchLevel)) {return [pscustomobject]@{Build=$null;Reason='InstancePatchLevelUnconfirmed'}}
    [pscustomobject]@{Build=$rows[0].RegistryPatchLevel;Reason='RegistryPatchLevelObserved'}
}
function Compare-SqlManiakSqlServerFciNode {
    <#
    .SYNOPSIS
    Compares registry PatchLevel across operator-declared physical nodes.
    .DESCRIPTION
    Running engine observation remains separate, no inferred failover readiness.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$ClusterName,[Parameter(Mandatory)][ValidateCount(2,16)][string[]]$Nodes,
        [Parameter(Mandatory)][string]$InstanceName,[Parameter(Mandatory)][AllowEmptyCollection()][object[]]$ComponentInventory,
        [psobject]$EngineObservation,[datetimeoffset]$AsOfUtc=[datetimeoffset]::UtcNow,[ValidateRange(1,168)][int]$MaxAgeHours=24)
    $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($node in $Nodes) {if ([string]::IsNullOrWhiteSpace($node) -or -not $seen.Add($node)) {throw 'Invalid or duplicate physical node.'}}
    $active=$null;$running=$null
    if ($null -ne $EngineObservation -and (Get-SqlAuditText $EngineObservation 'Status') -eq 'Observed' -and
        (Get-SqlAuditText $EngineObservation 'IsClustered') -eq 'Yes' -and (Get-SqlAuditText $EngineObservation 'InstanceName') -ieq $InstanceName -and
        (Get-SqlAuditText $EngineObservation 'PhysicalNode') -in $Nodes -and (Test-SqlAuditBuild (Get-SqlAuditText $EngineObservation 'ProductVersion')) -and
        (Test-SqlAuditFresh -Item $EngineObservation -AsOfUtc $AsOfUtc -MaxAgeHours $MaxAgeHours)) {
        $active=$EngineObservation.PhysicalNode;$running=$EngineObservation.ProductVersion
    }
    $values=@(foreach ($node in $Nodes) {Get-SqlAuditRegistryEvidence -Components $ComponentInventory -Node $node -InstanceName $InstanceName -AsOfUtc $AsOfUtc -MaxAgeHours $MaxAgeHours})
    for ($i=0;$i -lt $Nodes.Count;$i++) {
        for ($j=$i+1;$j -lt $Nodes.Count;$j++) {
            $a=$values[$i];$b=$values[$j]
            $status=if (-not $a.Build -or -not $b.Build) {'NotComparable'} elseif ($a.Build -ceq $b.Build) {'SameRegistryPatchLevel'} else {'DifferentRegistryPatchLevel'}
            [pscustomobject]@{Cluster=$ClusterName;InstanceName=$InstanceName;NodeA=$Nodes[$i];NodeB=$Nodes[$j];RegistryPatchLevelA=$a.Build;RegistryPatchLevelB=$b.Build;ReasonA=$a.Reason;ReasonB=$b.Reason;ComparisonStatus=$status;RunningPhysicalNode=$active;RunningEngineBuild=$running;ClusterMembership='OperatorDeclared';FailoverReadiness='NotAssessed';ExecutionAuthorized=$false}
        }
    }
}
