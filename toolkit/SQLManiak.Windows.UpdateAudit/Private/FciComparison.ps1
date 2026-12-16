function Assert-UpdateAuditFciGroup {
    param([object]$Group)
    Assert-UpdateAuditPolicyFields $Group @('ClusterName','Nodes')
    Assert-UpdateAuditPolicyText $Group.ClusterName
    if ($Group.Nodes -isnot [array] -or $Group.Nodes.Count -lt 2 -or $Group.Nodes.Count -gt 16) { throw 'Specify 2–16 declared physical nodes.' }
    $requested=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $physical=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($node in $Group.Nodes) {
        Assert-UpdateAuditPolicyFields $node @('RequestedComputerName','ComputerName')
        Assert-UpdateAuditPolicyHost $node.RequestedComputerName
        Assert-UpdateAuditPolicyHost $node.ComputerName
        if (-not $requested.Add($node.RequestedComputerName) -or -not $physical.Add($node.ComputerName)) { throw 'Duplicate requested or physical node name.' }
    }
}

function Get-UpdateAuditFciNodeEvidence {
    param($Node,$InventoryMap,[datetimeoffset]$AsOfUtc,[int]$MaxAgeHours)
    $key=$Node.RequestedComputerName
    $missing=[pscustomobject]@{Item=$null;Reason='TargetNotCollected';Start=$null;End=$null;FullBuild=$null;BuildFamily=$null;Reboot=$null}
    if (-not $InventoryMap.ContainsKey($key)) { return $missing }
    $item=$InventoryMap[$key]
    if ([string]::IsNullOrWhiteSpace($item.ComputerName) -or $item.ComputerName -ine $Node.ComputerName) {
        $missing.Reason='TargetIdentityUnconfirmed';return $missing
    }
    try {
        $start=ConvertTo-UpdateAuditPolicyUtc $item.StartedUtc
        $end=ConvertTo-UpdateAuditPolicyUtc $item.CompletedUtc
        if ($start -gt $end -or $end -gt $AsOfUtc -or $start -lt $AsOfUtc.AddHours(-$MaxAgeHours)) { throw 'Invalid observation window.' }
    } catch { $missing.Reason='ObservationStaleOrInvalid';return $missing }
    $result=[pscustomobject]@{Item=$item;Reason='';Start=$start;End=$end;FullBuild=$null;BuildFamily=$null;Reboot=$null}
    $state=Get-UpdateAuditComplianceSource $item 'SystemState'
    $os=Get-UpdateAuditComplianceSource $item 'OperatingSystem'
    if ($null -eq $state -or $state.Status -notin 'Observed','Partial' -or $state.Records.Count -ne 1) { return $result }
    $record=$state.Records[0]
    $full=Get-UpdateAuditProperty $record 'FullBuild'
    if ($null -ne $os -and $os.Status -eq 'Observed' -and $os.Records.Count -eq 1 -and
        (Get-UpdateAuditProperty $record 'BuildStatus') -ceq 'Observed' -and $full -is [string] -and $full -match '^([0-9]{1,6})\.([0-9]{1,9})$') {
        $build=[int]$Matches[1];$ubr=[int]$Matches[2]
        if ([string](Get-UpdateAuditProperty $os.Records[0] 'BuildNumber') -ceq [string]$build -and
            [string](Get-UpdateAuditProperty $record 'BuildNumber') -ceq [string]$build -and
            [string](Get-UpdateAuditProperty $record 'RegistryBuildNumber') -ceq [string]$build -and
            [string](Get-UpdateAuditProperty $record 'UBR') -ceq [string]$ubr) {
            $result.FullBuild="$build.$ubr";$result.BuildFamily=$build
        }
    }
    $signals=@(foreach ($field in 'CBSRebootPending','WindowsUpdateRebootRequired','PendingFileRenameOperations','PendingFileRenameOperations2','WuaRebootRequired') {
        $value=Get-UpdateAuditProperty $record $field
        if ($value -cin 'Observed','NotObserved') { $value } else { 'Unknown' }
    })
    $assessment=Get-UpdateAuditProperty $record 'RebootAssessment'
    if ($signals -ccontains 'Observed' -and $assessment -ceq 'SignalObserved') { $result.Reboot='SignalObserved' }
    elseif (@($signals | Where-Object { $_ -cne 'NotObserved' }).Count -eq 0 -and $assessment -ceq 'NoSelectedSignalObserved') { $result.Reboot='NoSelectedSignalObserved' }
    return $result
}

function New-UpdateAuditFciDelta {
    param($Group,$NodeA,$NodeB,$Source,$Status,$Reason,$ValueA=$null,$ValueB=$null,
        [AllowEmptyCollection()][string[]]$OnlyOnA=@(),[AllowEmptyCollection()][string[]]$OnlyOnB=@(),
        [AllowEmptyCollection()][string[]]$StateDifferences=@())
    [pscustomobject][ordered]@{
        ClusterName=$Group;NodeA=$NodeA;NodeB=$NodeB;Source=$Source;ComparisonStatus=$Status;Reason=$Reason
        ValueA=$ValueA;ValueB=$ValueB;OnlyOnA=@($OnlyOnA);OnlyOnB=@($OnlyOnB);StateDifferences=@($StateDifferences)
        ComplianceStatus='NotAssessed'
    }
}

function Compare-SqlManiakWindowsUpdateFciNode {
    <#
    .SYNOPSIS
    Compares declared physical Windows nodes using supplied observations.
    .DESCRIPTION
    Not cluster discovery, validation, failover readiness or patch compliance.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Inventory,
        [Parameter(Mandatory)][psobject]$Group,
        [ValidateRange(1,8760)][int]$MaxAgeHours=24,
        [ValidateRange(1,1440)][int]$MaxComparisonSpanMinutes=60,
        [datetimeoffset]$AsOfUtc=[datetimeoffset]::UtcNow
    )
    Assert-UpdateAuditFciGroup $Group
    if ($Inventory.Count -gt 0) { Assert-UpdateAuditSnapshotInventory -Inventory $Inventory }
    $map=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($item in $Inventory) { $map.Add((Get-UpdateAuditSnapshotKey $item),$item) }
    $nodes=@(foreach ($node in $Group.Nodes) { Get-UpdateAuditFciNodeEvidence $node $map $AsOfUtc $MaxAgeHours })
    for ($i=0;$i -lt $nodes.Count;$i++) {
        for ($j=$i+1;$j -lt $nodes.Count;$j++) {
            $a=$nodes[$i];$b=$nodes[$j]
            $nameA=$Group.Nodes[$i].ComputerName;$nameB=$Group.Nodes[$j].ComputerName
            if ($a.Reason -or $b.Reason) {
                New-UpdateAuditFciDelta $Group.ClusterName $nameA $nameB Pair NotComparable 'NodeEvidenceUnavailable' $a.Reason $b.Reason
                continue
            }
            $earliest=if ($a.Start -lt $b.Start) {$a.Start} else {$b.Start}
            $latest=if ($a.End -gt $b.End) {$a.End} else {$b.End}
            if (($latest-$earliest).TotalMinutes -gt $MaxComparisonSpanMinutes) {
                New-UpdateAuditFciDelta $Group.ClusterName $nameA $nameB Pair NotComparable 'ComparisonSpanExceeded'
                continue
            }
            foreach ($sourceName in 'FullBuild','QFE','DISM','RebootSignal') {
                if ($sourceName -in 'FullBuild','RebootSignal') {
                    if ($sourceName -eq 'FullBuild') {$v1=$a.FullBuild;$v2=$b.FullBuild} else {$v1=$a.Reboot;$v2=$b.Reboot}
                    if ($null -eq $v1 -or $null -eq $v2) {New-UpdateAuditFciDelta $Group.ClusterName $nameA $nameB $sourceName NotComparable EvidenceUnavailable $v1 $v2;continue}
                    $status=if ($v1 -ceq $v2) {'SameObserved'} else {'DifferentObserved'}
                    New-UpdateAuditFciDelta $Group.ClusterName $nameA $nameB $sourceName $status Compared $v1 $v2
                    continue
                }
                if ($null -eq $a.BuildFamily -or $null -eq $b.BuildFamily -or $a.BuildFamily -ne $b.BuildFamily) {
                    New-UpdateAuditFciDelta $Group.ClusterName $nameA $nameB $sourceName NotComparable BuildFamilyUnconfirmedOrDifferent
                    continue
                }
                $s1=Get-UpdateAuditComplianceSource $a.Item $sourceName
                $s2=Get-UpdateAuditComplianceSource $b.Item $sourceName
                if ($null -eq $s1 -or $null -eq $s2 -or $s1.Status -ne 'Observed' -or $s2.Status -ne 'Observed') {
                    New-UpdateAuditFciDelta $Group.ClusterName $nameA $nameB $sourceName NotComparable IncompleteSource (Get-UpdateAuditProperty $s1 'Status') (Get-UpdateAuditProperty $s2 'Status')
                    continue
                }
                try {$m1=Get-UpdateAuditRecordMap $s1;$m2=Get-UpdateAuditRecordMap $s2}
                catch { New-UpdateAuditFciDelta $Group.ClusterName $nameA $nameB $sourceName NotComparable AmbiguousRecords;continue }
                $onlyA=@($m1.Keys | Where-Object {-not $m2.ContainsKey($_)} | Sort-Object)
                $onlyB=@($m2.Keys | Where-Object {-not $m1.ContainsKey($_)} | Sort-Object)
                $states=@(foreach ($id in @($m1.Keys | Sort-Object)) {
                    if ($m2.ContainsKey($id) -and $m1[$id] -ine $m2[$id]) { "$id : $($m1[$id]) -> $($m2[$id])" }
                })
                $status=if ($onlyA.Count+$onlyB.Count+$states.Count -gt 0) {'DifferentObserved'} else {'SameObserved'}
                New-UpdateAuditFciDelta $Group.ClusterName $nameA $nameB $sourceName $status Compared $m1.Count $m2.Count $onlyA $onlyB $states
            }
        }
    }
}
