function ConvertTo-UpdateAuditPolicyUtc {
    param([object] $Value)
    if ($Value -is [datetimeoffset]) { return $Value.ToUniversalTime() }
    if ($Value -is [datetime] -and $Value.Kind -ne [DateTimeKind]::Unspecified) {
        return ([datetimeoffset]$Value).ToUniversalTime()
    }
    if ($Value -isnot [string] -or $Value -cnotmatch '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,7})?(Z|[+-]\d{2}:\d{2})$') { throw 'Expected an explicit ISO timestamp with offset.' }
    $parsed=[datetimeoffset]::MinValue
    if (-not [datetimeoffset]::TryParse($Value,[cultureinfo]::InvariantCulture,[Globalization.DateTimeStyles]::None,[ref]$parsed)) { throw 'Invalid timestamp.' }
    return $parsed.ToUniversalTime()
}

function ConvertTo-UpdateAuditPolicyNumber {
    param([object]$Value,[int]$Minimum,[int]$Maximum)
    if ($Value -isnot [int] -and $Value -isnot [long]) { throw 'Expected integer policy value.' }
    if ($Value -lt $Minimum -or $Value -gt $Maximum) { throw 'Policy integer outside allowed range.' }
    return [int]$Value
}

function Assert-UpdateAuditPolicyText {
    param([object]$Value)
    if ($Value -isnot [string] -or [string]::IsNullOrWhiteSpace($Value) -or $Value.Trim() -cne $Value -or $Value.Length -gt 256 -or $Value -match '[\x00-\x1f]') { throw 'Invalid policy text.' }
}

function Assert-UpdateAuditPolicyHost {
    param([object]$Value)
    Assert-UpdateAuditPolicyText $Value
    if ($Value -notmatch '^[A-Za-z0-9][A-Za-z0-9.-]{0,252}$') { throw 'Expected exact host label, not a pattern.' }
}

function Assert-UpdateAuditPolicyFields {
    param([object]$Value,[string[]]$Names)
    if ($null -eq $Value -or $Value -isnot [pscustomobject]) { throw 'Expected policy object.' }
    $actual=@($Value.PSObject.Properties.Name)
    if ($actual.Count -ne $Names.Count) { throw 'Unexpected or missing policy field.' }
    foreach ($name in $Names) { if ($actual -cnotcontains $name) { throw 'Unexpected or missing policy field.' } }
}

function Assert-UpdateAuditBaseline {
    param([object]$Baseline)
    Assert-UpdateAuditPolicyFields $Baseline @('Format','SchemaVersion','BaselineId','BaselineVersion','ApprovedBy','ApprovedUtc','ValidFromUtc','ValidUntilUtc','MaxAgeHours','Targets','BuildNumber','MinimumUBR','RequiredKB','RequireNoRebootSignal','Exceptions')
    if ((ConvertTo-UpdateAuditPolicyNumber $Baseline.SchemaVersion 1 1) -ne 1 -or $Baseline.Format -cne 'SQLManiak.Windows.UpdateAudit.Baseline') { throw 'Unknown baseline schema.' }
    Assert-UpdateAuditPolicyText $Baseline.BaselineId
    Assert-UpdateAuditPolicyText $Baseline.BaselineVersion
    Assert-UpdateAuditPolicyText $Baseline.ApprovedBy
    $approved=ConvertTo-UpdateAuditPolicyUtc $Baseline.ApprovedUtc
    $from=ConvertTo-UpdateAuditPolicyUtc $Baseline.ValidFromUtc
    $until=ConvertTo-UpdateAuditPolicyUtc $Baseline.ValidUntilUtc
    if ($approved -gt $from -or $from -ge $until) { throw 'Invalid baseline validity interval.' }
    [void](ConvertTo-UpdateAuditPolicyNumber $Baseline.MaxAgeHours 1 8760)
    [void](ConvertTo-UpdateAuditPolicyNumber $Baseline.BuildNumber 1 999999)
    [void](ConvertTo-UpdateAuditPolicyNumber $Baseline.MinimumUBR 0 999999999)
    if ($Baseline.RequireNoRebootSignal -isnot [bool]) { throw 'RequireNoRebootSignal must be Boolean.' }
    if ($Baseline.Targets -isnot [array] -or $Baseline.Targets.Count -eq 0 -or $Baseline.Targets.Count -gt 1024 -or
        $Baseline.RequiredKB -isnot [array] -or $Baseline.Exceptions -isnot [array]) { throw 'Invalid baseline array.' }
    $targets=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($target in $Baseline.Targets) {
        Assert-UpdateAuditPolicyFields $target @('RequestedComputerName','ComputerName')
        Assert-UpdateAuditPolicyHost $target.RequestedComputerName
        Assert-UpdateAuditPolicyHost $target.ComputerName
        if (-not $targets.Add($target.RequestedComputerName)) { throw 'Duplicate baseline target.' }
    }
    $rules=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    [void]$rules.Add('BuildFloor')
    if ($Baseline.RequireNoRebootSignal) { [void]$rules.Add('RebootSignal') }
    foreach ($requirement in $Baseline.RequiredKB) {
        Assert-UpdateAuditPolicyFields $requirement @('KB','AcceptedReplacementKB')
        if ($requirement.KB -isnot [string] -or $requirement.KB -cnotmatch '^KB[0-9]{5,10}$' -or
            -not $rules.Add("KB:$($requirement.KB)") -or $requirement.AcceptedReplacementKB -isnot [array]) { throw 'Invalid or duplicate KB requirement.' }
        $ids=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        [void]$ids.Add($requirement.KB)
        foreach ($replacement in $requirement.AcceptedReplacementKB) {
            if ($replacement -isnot [string] -or $replacement -cnotmatch '^KB[0-9]{5,10}$' -or -not $ids.Add($replacement)) { throw 'Invalid or duplicate approved replacement.' }
        }
    }
    $exceptions=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($exception in $Baseline.Exceptions) {
        Assert-UpdateAuditPolicyFields $exception @('Target','RuleId','ApprovedBy','Reason','EffectiveUtc','ExpiresUtc')
        Assert-UpdateAuditPolicyText $exception.RuleId
        Assert-UpdateAuditPolicyText $exception.Target
        Assert-UpdateAuditPolicyText $exception.ApprovedBy
        Assert-UpdateAuditPolicyText $exception.Reason
        if (-not $targets.Contains($exception.Target) -or -not $rules.Contains($exception.RuleId) -or
            -not $exceptions.Add("$($exception.Target)|$($exception.RuleId)")) { throw 'Invalid or duplicate exception scope.' }
        $start=ConvertTo-UpdateAuditPolicyUtc $exception.EffectiveUtc
        $end=ConvertTo-UpdateAuditPolicyUtc $exception.ExpiresUtc
        if ($start -lt $from -or $end -gt $until -or $start -ge $end) { throw 'Invalid exception validity interval.' }
    }
}

function Import-SqlManiakWindowsUpdateBaseline {
    <#
    .SYNOPSIS
    Reads and validates an operator-approved baseline JSON from trusted local storage.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path)
    $full=Resolve-UpdateAuditSnapshotPath $Path
    $stream=[IO.File]::Open($full,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
    try {
        if ($stream.Length -le 0 -or $stream.Length -gt 1MB) { throw 'Invalid baseline file size.' }
        $reader=[IO.StreamReader]::new($stream,[Text.UTF8Encoding]::new($false,$true),$false)
        try { $json=$reader.ReadToEnd() } finally { $reader.Dispose() }
    } finally { $stream.Dispose() }
    $baseline=ConvertFrom-UpdateAuditSnapshotJson $json
    Assert-UpdateAuditBaseline $baseline
    $baseline
}

function New-UpdateAuditComplianceRule {
    param([string]$RuleId,[string]$Status,[string]$Reason,[string]$Expected,[string]$Evidence)
    [pscustomobject][ordered]@{
        RuleId=$RuleId;Status=$Status;OriginalStatus=$Status;Reason=$Reason;Expected=$Expected;Evidence=$Evidence
        ExceptionApplied=$false;ExceptionReason=$null;ExceptionApprovedBy=$null;ExceptionExpiresUtc=$null
    }
}

function Get-UpdateAuditComplianceSource {
    param([object]$Item,[string]$Name)
    $sourceMatches=@($Item.Sources | Where-Object Source -CEQ $Name)
    if ($sourceMatches.Count -eq 1) { return $sourceMatches[0] }
    return $null
}

function Get-UpdateAuditComplianceRules {
    param([object]$Item,[object]$Baseline)
    $minimum="$($Baseline.BuildNumber).$($Baseline.MinimumUBR)"
    $state=Get-UpdateAuditComplianceSource $Item 'SystemState'
    $os=Get-UpdateAuditComplianceSource $Item 'OperatingSystem'
    $record=$null
    $build=$null;$ubr=$null
    if ($null -ne $state -and $state.Status -in 'Observed','Partial' -and $state.Records.Count -eq 1) { $record=$state.Records[0] }
    $full=Get-UpdateAuditProperty $record 'FullBuild'
    $known=$false
    if ($null -ne $os -and $os.Status -eq 'Observed' -and $os.Records.Count -eq 1 -and
        (Get-UpdateAuditProperty $record 'BuildStatus') -eq 'Observed' -and
        $full -is [string] -and $full -match '^([0-9]{1,6})\.([0-9]{1,9})$') {
        $build=[int]$Matches[1];$ubr=[int]$Matches[2]
        $known=([string](Get-UpdateAuditProperty $os.Records[0] 'BuildNumber') -ceq [string]$build -and
            [string](Get-UpdateAuditProperty $record 'BuildNumber') -ceq [string]$build -and
            [string](Get-UpdateAuditProperty $record 'RegistryBuildNumber') -ceq [string]$build -and
            [string](Get-UpdateAuditProperty $record 'UBR') -ceq [string]$ubr)
    }
    if (-not $known -or $build -ne $Baseline.BuildNumber) {
        $reason=if ($known) {'BuildFamilyMismatch'} else {'BuildUnconfirmed'}
        New-UpdateAuditComplianceRule BuildFloor Unknown $reason $minimum $full
        foreach ($req in $Baseline.RequiredKB) { New-UpdateAuditComplianceRule "KB:$($req.KB)" Unknown $reason $req.KB '' }
        if ($Baseline.RequireNoRebootSignal) { New-UpdateAuditComplianceRule RebootSignal Unknown $reason 'NoSelectedSignalObserved' '' }
        return
    }
    if ($ubr -ge $Baseline.MinimumUBR) { New-UpdateAuditComplianceRule BuildFloor Compliant MinimumMet $minimum $full }
    else { New-UpdateAuditComplianceRule BuildFloor NonCompliant BelowMinimum $minimum $full }
    $qfe=Get-UpdateAuditComplianceSource $Item 'QFE'
    foreach ($req in $Baseline.RequiredKB) {
        $acceptable=@($req.KB)+@($req.AcceptedReplacementKB)
        $expected=$acceptable -join ','
        if ($null -eq $qfe -or $qfe.Status -ne 'Observed') { New-UpdateAuditComplianceRule "KB:$($req.KB)" Unknown QfeUnavailable $expected ''; continue }
        $matched=$null
        $ambiguous=$false
        foreach ($candidate in $acceptable) {
            $found=@($qfe.Records | Where-Object { $observedId=Get-UpdateAuditProperty $_ 'Id'; $observedId -is [string] -and $observedId -ieq $candidate })
            if ($found.Count -gt 1) { $ambiguous=$true; continue }
            if ($found.Count -eq 1 -and (Get-UpdateAuditProperty $found[0] 'State') -ceq 'ReportedByQFE') { $matched=$candidate;break }
        }
        if ($null -ne $matched) {
            $reason=if ($matched -ceq $req.KB) {'RequiredKbObserved'} else {'ApprovedReplacementObserved'}
            New-UpdateAuditComplianceRule "KB:$($req.KB)" Compliant $reason $expected $matched
        } else {
            $reason=if ($ambiguous) {'AmbiguousQfeRecord'} else {'NoPositiveKbEvidence'}
            New-UpdateAuditComplianceRule "KB:$($req.KB)" Unknown $reason $expected ''
        }
    }
    if ($Baseline.RequireNoRebootSignal) {
        $signal=Get-UpdateAuditProperty $record 'RebootAssessment'
        $expected='NoSelectedSignalObserved'
        $values=@(foreach ($field in 'CBSRebootPending','WindowsUpdateRebootRequired','PendingFileRenameOperations','PendingFileRenameOperations2','WuaRebootRequired') {
            $value=Get-UpdateAuditProperty $record $field
            if ($value -cin 'Observed','NotObserved') { $value } else { 'Unknown' }
        })
        if ($values -ccontains 'Observed' -and $signal -ceq 'SignalObserved') { New-UpdateAuditComplianceRule RebootSignal NonCompliant RebootSignalObserved $expected $signal }
        elseif (@($values | Where-Object { $_ -cne 'NotObserved' }).Count -eq 0 -and $signal -ceq $expected) { New-UpdateAuditComplianceRule RebootSignal Compliant NoSelectedSignalObserved $expected $signal }
        else { New-UpdateAuditComplianceRule RebootSignal Unknown RebootEvidenceIncomplete $expected $signal }
    }
}

function New-UpdateAuditComplianceResult {
    param([object]$Baseline,[string]$Target,[string]$ComputerName,[datetimeoffset]$AsOfUtc,[string]$GateReason,[AllowEmptyCollection()][object[]]$Rules)
    $status='Unknown';$reason=$GateReason
    if ($null -eq $Rules) { $Rules=@() }
    if ($Rules.Count -gt 0) {
        if (@($Rules | Where-Object Status -eq NonCompliant).Count -gt 0) { $status='NonCompliant';$reason='RequirementFailed' }
        elseif (@($Rules | Where-Object Status -eq Unknown).Count -gt 0) { $reason='IncompleteOrExceptedEvidence' }
        else { $status='Compliant';$reason='AllRequirementsMet' }
    }
    [pscustomobject][ordered]@{
        BaselineId=$Baseline.BaselineId;BaselineVersion=$Baseline.BaselineVersion;Target=$Target;ComputerName=$ComputerName
        EvaluatedUtc=$AsOfUtc.ToUniversalTime().ToString('o');ComplianceStatus=$status;Reason=$reason;Rules=@($Rules)
    }
}

function Test-SqlManiakWindowsUpdateCompliance {
    <#
    .SYNOPSIS
    Evaluates explicit, time-bound, target-scoped baseline against supplied evidence.
    .DESCRIPTION
    No live calls, update actions, automatic supersedence or policy approval.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Inventory,
        [Parameter(Mandatory)][psobject]$Baseline,
        [datetimeoffset]$AsOfUtc=[datetimeoffset]::UtcNow
    )
    Assert-UpdateAuditBaseline $Baseline
    if ($Inventory.Count -gt 0) { Assert-UpdateAuditSnapshotInventory -Inventory $Inventory }
    $observed=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($item in $Inventory) { $observed.Add((Get-UpdateAuditSnapshotKey $item),$item) }
    $scope=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $valid=($AsOfUtc -ge (ConvertTo-UpdateAuditPolicyUtc $Baseline.ValidFromUtc) -and $AsOfUtc -lt (ConvertTo-UpdateAuditPolicyUtc $Baseline.ValidUntilUtc))
    foreach ($target in $Baseline.Targets) {
        $key=$target.RequestedComputerName
        [void]$scope.Add($key)
        if (-not $observed.ContainsKey($key)) { New-UpdateAuditComplianceResult $Baseline $key '' $AsOfUtc TargetNotCollected @();continue }
        $item=$observed[$key]
        $name=$item.ComputerName
        if (-not $valid) { New-UpdateAuditComplianceResult $Baseline $key $name $AsOfUtc BaselineNotEffective @();continue }
        if ([string]::IsNullOrWhiteSpace($name) -or $name -ine $target.ComputerName) { New-UpdateAuditComplianceResult $Baseline $key $name $AsOfUtc TargetIdentityUnconfirmed @();continue }
        $fresh=$false
        try {
            $start=ConvertTo-UpdateAuditPolicyUtc $item.StartedUtc
            $end=ConvertTo-UpdateAuditPolicyUtc $item.CompletedUtc
            $fresh=($start -le $end -and $end -le $AsOfUtc -and $start -ge $AsOfUtc.AddHours(-$Baseline.MaxAgeHours))
        } catch { $fresh=$false }
        if (-not $fresh) { New-UpdateAuditComplianceResult $Baseline $key $name $AsOfUtc ObservationStaleOrInvalid @();continue }
        $rules=@(Get-UpdateAuditComplianceRules $item $Baseline)
        foreach ($rule in $rules) {
            # An exception is never positive evidence or an automatic compliance approval.
            if ($rule.Status -eq 'Compliant') { continue }
            foreach ($exception in $Baseline.Exceptions) {
                if ($exception.Target -ieq $key -and $exception.RuleId -ieq $rule.RuleId -and
                    $AsOfUtc -ge (ConvertTo-UpdateAuditPolicyUtc $exception.EffectiveUtc) -and $AsOfUtc -lt (ConvertTo-UpdateAuditPolicyUtc $exception.ExpiresUtc)) {
                    $rule.Status='Unknown';$rule.Reason='ActiveException';$rule.ExceptionApplied=$true
                    $rule.ExceptionReason=$exception.Reason;$rule.ExceptionApprovedBy=$exception.ApprovedBy;$rule.ExceptionExpiresUtc=ConvertTo-UpdateAuditPolicyUtc $exception.ExpiresUtc
                }
            }
        }
        New-UpdateAuditComplianceResult $Baseline $key $name $AsOfUtc '' $rules
    }
    foreach ($key in $observed.Keys) {
        if (-not $scope.Contains($key)) { New-UpdateAuditComplianceResult $Baseline $key $observed[$key].ComputerName $AsOfUtc OutsideBaselineScope @() }
    }
}
