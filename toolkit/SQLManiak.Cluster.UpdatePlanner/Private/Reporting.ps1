function Get-ClusterPlannerReportRows {
    param([psobject]$Schedule)
    foreach ($c in $Schedule.ClusterResults) {
        [pscustomobject][ordered]@{RecordType='ClusterSummary';Cluster=$c.Cluster;Node='';Status=$c.Status;Reason=$c.Reason;SqlActivity='';NodeState='';WindowStartLocal='';WindowEndLocal='';WindowStartUtc='';WindowEndUtc='';SqlRoles='';OtherOwnedGroups='';SameWindowNodeCount='';WindowsEvidence='';WindowsBuild='';WindowsReboot='';RequiresReview=$true}
    }
    foreach ($r in $Schedule.Plan) {
        [pscustomobject][ordered]@{RecordType='NodeProposal';Cluster=$r.Cluster;Node=$r.Node;Status=$r.PlanStatus;Reason=$r.Reason;SqlActivity=$r.SqlActivity;NodeState=$r.NodeState
            WindowStartLocal=$r.WindowStartLocal;WindowEndLocal=$r.WindowEndLocal;WindowStartUtc=$r.WindowStartUtc;WindowEndUtc=$r.WindowEndUtc;SqlRoles=($r.SqlRoles -join '; ');OtherOwnedGroups=($r.OtherOwnedGroups -join '; ')
            SameWindowNodeCount=$r.PortfolioSameWindowNodeCount;WindowsEvidence=(Get-ClusterPlannerProperty $r 'WindowsEvidenceStatus');WindowsBuild=(Get-ClusterPlannerProperty $r 'WindowsFullBuild');WindowsReboot=(Get-ClusterPlannerProperty $r 'WindowsRebootAssessment');RequiresReview=$true}
    }
}

function ConvertTo-ClusterPlannerCsvCell {
    param([AllowNull()][object]$Value)
    if ($Value -is [string] -and ($Value -match '^\s*[=+\-@]' -or $Value -match '^[\t\r\n]')) {return "'$Value"}
    $Value
}

function Export-SqlManiakClusterUpdateSchedule {
    <#
    .SYNOPSIS
    Creates a standalone local advisory JSON, CSV, HTML or text email draft; never sends email.
    #>
    [CmdletBinding(SupportsShouldProcess,ConfirmImpact='Low')]
    param([Parameter(Mandatory)][psobject]$Schedule,[Parameter(Mandatory)][ValidateSet('JSON','CSV','HTML','Text')][string]$Format,
        [Parameter(Mandatory)][string]$Path)
    Assert-ClusterPlannerSchedule -Schedule $Schedule
    $extension=@{JSON='.json';CSV='.csv';HTML='.html';Text='.txt'}[$Format]
    if (-not [IO.Path]::IsPathFullyQualified($Path) -or $Path.StartsWith('\\') -or $Path.StartsWith('//') -or
        [IO.Path]::GetExtension($Path) -ine $extension -or ($IsWindows -and $Path.Substring(2).Contains(':'))) {throw 'Use an absolute local path with the expected extension.'}
    $full=[IO.Path]::GetFullPath($Path)
    if (-not [IO.Directory]::Exists([IO.Path]::GetDirectoryName($full)) -or [IO.File]::Exists($full)) {throw 'Parent directory must exist; overwrite is not supported.'}
    $rows=@(Get-ClusterPlannerReportRows -Schedule $Schedule)
    $notice='PROPOZYCJA - wymaga zatwierdzenia, ponownego odczytu WSFC i weryfikacji dostepnosci. Brak zgody na rownolegle aktualizacje. Nie wykonuje failover ani instalacji.'
    $heading="Plan aktualizacji WSFC | piatek $($Schedule.Friday) | $($Schedule.TimeZoneId) | ocena $($Schedule.GeneratedUtc)"
    switch ($Format) {
        JSON {
            $content=ConvertTo-Json -InputObject ([pscustomobject]@{Format='SQLManiak.Cluster.UpdatePlanner.Report';SchemaVersion=1;Friday=$Schedule.Friday;TimeZoneId=$Schedule.TimeZoneId;GeneratedUtc=$Schedule.GeneratedUtc;Advisory=$notice;Rows=$rows}) -Depth 8
        }
        CSV {
            $safe=@(foreach ($row in $rows) {
                $values=[ordered]@{Friday=(ConvertTo-ClusterPlannerCsvCell $Schedule.Friday);TimeZoneId=(ConvertTo-ClusterPlannerCsvCell $Schedule.TimeZoneId);GeneratedUtc=$Schedule.GeneratedUtc}
                foreach ($prop in $row.PSObject.Properties) {$values[$prop.Name]=ConvertTo-ClusterPlannerCsvCell $prop.Value}
                [pscustomobject]$values
            })
            $content=($safe | ConvertTo-Csv -NoTypeInformation) -join [Environment]::NewLine
        }
        HTML {
            $b=[Text.StringBuilder]::new()
            [void]$b.AppendLine('<!doctype html><html lang="pl"><head><meta charset="utf-8"><title>SQLManiak Cluster Update Planner</title><style>body{font-family:Segoe UI,Arial,sans-serif;background:#f2f5f8;color:#142b41;margin:24px}main{background:white;padding:22px;border:1px solid #d2dbe3}h1{font-size:24px}p{line-height:1.5}.table{overflow:auto}table{border-collapse:collapse;font-size:13px;width:100%}th,td{border:1px solid #d2dbe3;padding:8px;text-align:left;vertical-align:top}th{background:#173b59;color:white}tr:nth-child(even){background:#f2f5f8}</style></head><body><main>')
            [void]$b.AppendLine('<h1>SQLManiak Cluster Update Planner</h1><p>'+[Net.WebUtility]::HtmlEncode($heading)+'</p><p>'+[Net.WebUtility]::HtmlEncode($notice)+'</p><div class="table"><table><thead><tr>')
            $columns=@($rows[0].PSObject.Properties.Name)
            foreach ($column in $columns) {[void]$b.Append('<th>'+[Net.WebUtility]::HtmlEncode($column)+'</th>')}
            [void]$b.AppendLine('</tr></thead><tbody>')
            foreach ($row in $rows) {
                [void]$b.Append('<tr>')
                foreach ($column in $columns) {[void]$b.Append('<td>'+[Net.WebUtility]::HtmlEncode([string]$row.$column)+'</td>')}
                [void]$b.AppendLine('</tr>')
            }
            [void]$b.AppendLine('</tbody></table></div></main></body></html>')
            $content=$b.ToString()
        }
        Text {
            $lines=@("Temat: $heading",'','Dzien dobry,','Ponizej propozycja harmonogramu aktualizacji.',$notice,'')
            foreach ($row in $rows) {
                if ($row.RecordType -eq 'ClusterSummary') {$lines+=@("Klaster: $($row.Cluster) | $($row.Status) | $($row.Reason)")}
                elseif ($row.Status -eq 'Proposed') {$lines+=@("$($row.Cluster) / $($row.Node) ($($row.SqlActivity)): $($row.WindowStartLocal) - $($row.WindowEndLocal)")}
                else {$lines+=@("$($row.Cluster) / $($row.Node): BRAK OKNA | $($row.Reason)")}
            }
            $lines+=@('','Prosze o weryfikacje i zatwierdzenie kolejnosci prac.','')
            $content=$lines -join [Environment]::NewLine
        }
    }
    $encoding=[Text.UTF8Encoding]::new($Format -eq 'CSV')
    $bytes=$encoding.GetBytes($content)
    $preamble=$encoding.GetPreamble()
    if ($bytes.Length -gt 64MB) {throw 'Report exceeds 64 MiB.'}
    if ($PSCmdlet.ShouldProcess($full,"Create advisory $Format report")) {
        $stream=[IO.File]::Open($full,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
        try {
            if ($preamble.Length -gt 0) {$stream.Write($preamble,0,$preamble.Length)}
            $stream.Write($bytes,0,$bytes.Length)
        } finally {$stream.Dispose()}
        Get-Item -LiteralPath $full
    }
}
