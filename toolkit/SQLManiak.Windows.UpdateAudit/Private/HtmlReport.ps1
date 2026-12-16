function ConvertTo-UpdateAuditHtmlText {
    param([object]$Value)
    if ($null -eq $Value) { return '' }
    if ($Value -is [array]) {
        $Value=(@(foreach ($entry in $Value) { [string]$entry }) -join '; ')
    }
    return [System.Net.WebUtility]::HtmlEncode([string]$Value)
}

function Add-UpdateAuditHtmlTable {
    param([Text.StringBuilder]$Builder,[string[]]$Columns,[AllowEmptyCollection()][object[]]$Rows)
    if ($null -eq $Rows -or $Rows.Count -eq 0) { [void]$Builder.AppendLine('<p>No rows.</p>');return }
    [void]$Builder.AppendLine('<div class="table-wrap"><table><thead><tr>')
    foreach ($column in $Columns) { [void]$Builder.Append('<th scope="col">'+(ConvertTo-UpdateAuditHtmlText $column)+'</th>') }
    [void]$Builder.AppendLine('</tr></thead><tbody>')
    foreach ($row in $Rows) {
        [void]$Builder.Append('<tr>')
        foreach ($column in $Columns) {
            $value=$null
            if ($null -ne $row) {
                $property=$row.PSObject.Properties[$column]
                if ($null -ne $property) {$value=$property.Value}
            }
            [void]$Builder.Append('<td>'+(ConvertTo-UpdateAuditHtmlText $value)+'</td>')
        }
        [void]$Builder.AppendLine('</tr>')
    }
    [void]$Builder.AppendLine('</tbody></table></div>')
}

function Export-SqlManiakWindowsUpdateHtmlReport {
    <#
    .SYNOPSIS
    Creates a standalone, escaped, local HTML report from supplied observations.
    .DESCRIPTION
    Optional baseline and declared FCI groups are evaluated offline against the same inventory.
    An optional supplied snapshot delta is shown separately; it is not joined or reverified.
    #>
    [CmdletBinding(SupportsShouldProcess,ConfirmImpact='Low')]
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Inventory,
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Path,
        [psobject]$Baseline,
        [AllowEmptyCollection()][psobject[]]$FciGroup=@(),
        [AllowEmptyCollection()][psobject[]]$SnapshotDelta=@(),
        [ValidateRange(1,8760)][int]$MaxAgeHours=24,
        [ValidateRange(1,1440)][int]$MaxComparisonSpanMinutes=60,
        [datetimeoffset]$AsOfUtc=[datetimeoffset]::UtcNow
    )
    if (-not [IO.Path]::IsPathFullyQualified($Path) -or $Path.StartsWith('\\') -or $Path.StartsWith('//') -or
        [IO.Path]::GetExtension($Path) -ine '.html') { throw 'Specify an absolute local HTML path.' }
    if ($IsWindows -and $Path.Substring(2).Contains(':')) { throw 'Alternate data streams are not supported.' }
    $fullPath=[IO.Path]::GetFullPath($Path)
    if (-not [IO.Directory]::Exists([IO.Path]::GetDirectoryName($fullPath))) { throw 'Destination directory must already exist.' }
    if ([IO.File]::Exists($fullPath)) { throw 'Destination already exists.' }
    if ($Inventory.Count -gt 0) { Assert-UpdateAuditSnapshotInventory -Inventory $Inventory }
    $compliance=@()
    if ($PSBoundParameters.ContainsKey('Baseline')) {
        if ($null -eq $Baseline) { throw 'Baseline must not be null.' }
        $compliance=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $Inventory -Baseline $Baseline -AsOfUtc $AsOfUtc)
    }
    $groupNames=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $fci=@(foreach ($group in $FciGroup) {
        Assert-UpdateAuditFciGroup $group
        if (-not $groupNames.Add($group.ClusterName)) { throw 'Duplicate declared FCI group name.' }
        Compare-SqlManiakWindowsUpdateFciNode -Inventory $Inventory -Group $group -AsOfUtc $AsOfUtc -MaxAgeHours $MaxAgeHours -MaxComparisonSpanMinutes $MaxComparisonSpanMinutes
    })
    $builder=[Text.StringBuilder]::new()
    [void]$builder.AppendLine(@'
<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>SQLManiak Windows Update Audit</title>
<style>
:root{color-scheme:light;font-family:Segoe UI,Arial,sans-serif;color:#14243a;background:#edf2f7}
body{max-width:96rem;margin:0 auto;padding:24px}main{background:white;border:1px solid #d6e0ea;border-radius:12px;padding:24px}
h1{font-size:1.75rem;margin:0 0 8px}h2{font-size:1.3rem;color:#153b64;border-bottom:2px solid #dbe5ef;padding-bottom:8px;margin-top:30px}
h3{font-size:1.05rem;margin:20px 0 8px}p{line-height:1.5} .note{background:#edf4fb;padding:12px;border-left:4px solid #356f9e}
.table-wrap{overflow-x:auto;margin:8px 0 18px}table{border-collapse:collapse;width:100%;font-size:.875rem}
th{background:#173d63;color:white;text-align:left;white-space:nowrap}th,td{padding:8px 10px;border:1px solid #d8e2ec;vertical-align:top}
td{overflow-wrap:anywhere;min-width:5rem}tbody tr:nth-child(even){background:#f3f6fa}footer{margin-top:24px;font-size:.85rem;color:#42536a}
@media print{body{padding:0;background:white}main{border:0;padding:0}.table-wrap{overflow:visible}th{color:black;background:#e5eaf0}tr{break-inside:avoid}thead{display:table-header-group}}
</style></head><body><main>
<h1>SQLManiak Windows Update Audit</h1>
<p class="note">Read-only evidence report. Observed differences are not installation or removal proof. Compliance is limited to the supplied baseline. FCI groups are operator-declared physical targets, not verified cluster membership or failover readiness.</p>
'@)
    [void]$builder.AppendLine('<p>Evaluation UTC: '+(ConvertTo-UpdateAuditHtmlText ($AsOfUtc.ToUniversalTime().ToString('o')))+'</p>')
    [void]$builder.AppendLine('<h2>Inventory overview</h2>')
    $overview=@(foreach ($item in $Inventory) {
        $state=Get-UpdateAuditComplianceSource $item 'SystemState'
        $record=$null
        if ($null -ne $state -and $state.Status -in 'Observed','Partial' -and $state.Records.Count -eq 1) {$record=$state.Records[0]}
        $collectionStatus=Get-UpdateAuditProperty $item 'CollectionStatus'
        if ([string]::IsNullOrWhiteSpace($collectionStatus)) { $collectionStatus='NotReported' }
        [pscustomobject]@{
            Target=Get-UpdateAuditSnapshotKey $item;ComputerName=$item.ComputerName
            CompletedUtc=$item.CompletedUtc;CollectionStatus=$collectionStatus
            FullBuild=Get-UpdateAuditProperty $record 'FullBuild';BuildStatus=Get-UpdateAuditProperty $record 'BuildStatus'
            RebootAssessment=Get-UpdateAuditProperty $record 'RebootAssessment';UptimeSeconds=Get-UpdateAuditProperty $record 'UptimeSeconds'
        }
    })
    Add-UpdateAuditHtmlTable $builder @('Target','ComputerName','CompletedUtc','CollectionStatus','FullBuild','BuildStatus','RebootAssessment','UptimeSeconds') $overview
    [void]$builder.AppendLine('<h2>Source coverage</h2>')
    $sources=@(foreach ($item in $Inventory) {
        foreach ($source in $item.Sources) {
            [pscustomobject]@{Target=Get-UpdateAuditSnapshotKey $item;Source=$source.Source;Status=$source.Status;Reason=$source.Reason;RecordCount=$source.RecordCount;TotalAvailable=$source.TotalAvailable}
        }
    })
    Add-UpdateAuditHtmlTable $builder @('Target','Source','Status','Reason','RecordCount','TotalAvailable') $sources
    [void]$builder.AppendLine('<h2>Baseline compliance</h2>')
    if ($compliance.Count -eq 0) { [void]$builder.AppendLine('<p>NotAssessed: no baseline evaluation supplied.</p>') }
    else {
        [void]$builder.AppendLine('<p>Counts: Compliant '+@($compliance | Where-Object ComplianceStatus -eq Compliant).Count+
            '; NonCompliant '+@($compliance | Where-Object ComplianceStatus -eq NonCompliant).Count+
            '; Unknown '+@($compliance | Where-Object ComplianceStatus -eq Unknown).Count+'.</p>')
        Add-UpdateAuditHtmlTable $builder @('BaselineId','BaselineVersion','Target','ComputerName','EvaluatedUtc','ComplianceStatus','Reason') $compliance
        $rules=@(foreach ($item in $compliance) {
            foreach ($rule in $item.Rules) {
                [pscustomobject]@{
                    Target=$item.Target;RuleId=$rule.RuleId;Status=$rule.Status;OriginalStatus=$rule.OriginalStatus
                    Reason=$rule.Reason;Expected=$rule.Expected;Evidence=$rule.Evidence;ExceptionApplied=$rule.ExceptionApplied
                    ExceptionReason=$rule.ExceptionReason;ExceptionApprovedBy=$rule.ExceptionApprovedBy;ExceptionExpiresUtc=$rule.ExceptionExpiresUtc
                }
            }
        })
        Add-UpdateAuditHtmlTable $builder @('Target','RuleId','Status','OriginalStatus','Reason','Expected','Evidence','ExceptionApplied','ExceptionReason','ExceptionApprovedBy','ExceptionExpiresUtc') $rules
    }
    if ($FciGroup.Count -gt 0) {
        [void]$builder.AppendLine('<h2>Declared FCI node comparison</h2>')
        [void]$builder.AppendLine('<p>SameObserved means only the compared fields agree. NotComparable is not a match. Maximum age (hours): '+$MaxAgeHours+'; maximum observation span (minutes): '+$MaxComparisonSpanMinutes+'.</p>')
        Add-UpdateAuditHtmlTable $builder @('ClusterName','NodeA','NodeB','Source','ComparisonStatus','Reason','ValueA','ValueB','OnlyOnA','OnlyOnB','StateDifferences') $fci
    }
    if ($SnapshotDelta.Count -gt 0) {
        [void]$builder.AppendLine('<h2>Supplied before/after delta</h2><p>Separate supplied comparison; association with this inventory was not independently verified.</p>')
        Add-UpdateAuditHtmlTable $builder @('Target','Source','Change','Id','BeforeValue','AfterValue','Reason','ComplianceStatus') $SnapshotDelta
    }
    [void]$builder.AppendLine('<h2>Observed records</h2>')
    foreach ($item in $Inventory) {
        [void]$builder.AppendLine('<h3>'+(ConvertTo-UpdateAuditHtmlText (Get-UpdateAuditSnapshotKey $item))+'</h3>')
        foreach ($source in $item.Sources) {
            [void]$builder.AppendLine('<p><strong>'+(ConvertTo-UpdateAuditHtmlText $source.Source)+'</strong>: '+(ConvertTo-UpdateAuditHtmlText $source.Status)+'</p>')
            $columns=switch ($source.Source) {
                'OperatingSystem' {@('ComputerName','Caption','Version','BuildNumber','Architecture')}
                'SystemState' {@('ObservedUtc','FullBuild','BuildStatus','LastBootUtc','UptimeSeconds','BootStatus','RebootAssessment','CBSRebootPending','WindowsUpdateRebootRequired','PendingFileRenameOperations','PendingFileRenameOperations2','WuaRebootRequired')}
                'WUAHistory' {@('Id','Revision','Description','DateRaw','DateIso','Operation','ResultCode','HResult')}
                default {@('Id','Description','State','KB','DateRaw','DateIso','DateStatus')}
            }
            Add-UpdateAuditHtmlTable $builder $columns $source.Records
        }
    }
    [void]$builder.AppendLine('<footer>SQLManiak.Windows.UpdateAudit — sensitive infrastructure evidence; store and share only through approved channels.</footer></main></body></html>')
    $bytes=[Text.UTF8Encoding]::new($false).GetBytes($builder.ToString())
    if ($bytes.Length -gt 64MB) { throw 'HTML report exceeds 64 MiB.' }
    if ($PSCmdlet.ShouldProcess($fullPath,'Create standalone update audit HTML report')) {
        $stream=[IO.File]::Open($fullPath,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
        try {$stream.Write($bytes,0,$bytes.Length)} finally {$stream.Dispose()}
        Get-Item -LiteralPath $fullPath
    }
}
