function Resolve-SqlAuditPath {
    param([string]$Path,[string]$Extension)
    if (-not [IO.Path]::IsPathFullyQualified($Path) -or $Path.StartsWith('\\') -or $Path.StartsWith('//') -or
        [IO.Path]::GetExtension($Path) -ine $Extension -or ($IsWindows -and $Path.Substring(2).Contains(':'))) {throw 'Use an absolute local path with expected extension.'}
    $full=[IO.Path]::GetFullPath($Path)
    if (-not [IO.Directory]::Exists([IO.Path]::GetDirectoryName($full))) {throw 'Parent directory must exist.'}
    $full
}
function Read-SqlAuditText {
    param([string]$Path,[long]$MaxBytes)
    $stream=[IO.File]::Open($Path,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
    try {
        if ($stream.Length -le 0 -or $stream.Length -gt $MaxBytes) {throw 'Invalid artifact size.'}
        $reader=[IO.StreamReader]::new($stream,[Text.UTF8Encoding]::new($false,$true),$false)
        try {$reader.ReadToEnd()} finally {$reader.Dispose()}
    } finally {$stream.Dispose()}
}
function ConvertFrom-SqlAuditJson {
    param([string]$Json)
    $opts=@{InputObject=$Json;Depth=40;ErrorAction='Stop'}
    if ((Get-Command ConvertFrom-Json).Parameters.ContainsKey('DateKind')) {$opts.DateKind='String'}
    ConvertFrom-Json @opts
}
function Get-SqlAuditDigest {
    param([string]$Text)
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($Text)))
}
function Write-SqlAuditArtifact {
    param([string]$Path,[string]$Text,[bool]$Bom=$false)
    $encoding=[Text.UTF8Encoding]::new($Bom)
    $bytes=$encoding.GetBytes($Text);$preamble=$encoding.GetPreamble()
    if ($bytes.Length -gt 64MB) {throw 'Artifact exceeds 64 MiB.'}
    $stream=[IO.File]::Open($Path,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
    try {if ($preamble.Length -gt 0) {$stream.Write($preamble,0,$preamble.Length)};$stream.Write($bytes,0,$bytes.Length)} finally {$stream.Dispose()}
    Get-Item -LiteralPath $Path
}
function Assert-SqlAuditInventory {
    param([object[]]$EngineInventory,[object[]]$ComponentInventory)
    $targets=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($item in $EngineInventory) {
        if ((Get-SqlAuditProperty $item 'SchemaVersion') -ne 1 -or (Get-SqlAuditText $item 'ComplianceStatus') -ne 'NotAssessed' -or
            (Get-SqlAuditText $item 'Status') -notin 'Observed','Partial','Error' -or -not (Get-SqlAuditText $item 'RequestedInstance')) {throw 'Invalid engine inventory record.'}
        Assert-SqlAuditEndpoint $item.RequestedInstance
        if (-not $targets.Add($item.RequestedInstance)) {throw 'Duplicate engine identity.'}
        [void](ConvertTo-SqlAuditUtc $item.ObservedUtc)
        if ($item.Status -eq 'Observed' -and (-not (Get-SqlAuditText $item 'ServerName') -or -not (Get-SqlAuditText $item 'PhysicalNode') -or -not (Get-SqlAuditText $item 'InstanceName') -or -not (Test-SqlAuditBuild $item.ProductVersion))) {throw 'Invalid observed engine identity or build.'}
        if ($item.AgRows -isnot [array] -or $item.AgStatus -notin 'NotRequested','NotEnabledObserved','LocalRowsObserved','Unknown','Error') {throw 'Invalid AG evidence.'}
    }
    $nodes=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($item in $ComponentInventory) {
        $name=Get-SqlAuditText $item 'ComputerName'
        if ((Get-SqlAuditProperty $item 'SchemaVersion') -ne 1 -or (Get-SqlAuditText $item 'EvidenceKind') -ne 'LocalRegistry' -or
            (Get-SqlAuditText $item 'ComplianceStatus') -ne 'NotAssessed' -or -not $name -or -not $nodes.Add($name) -or $item.Sources -isnot [array]) {throw 'Invalid or duplicate component observation.'}
        [void](ConvertTo-SqlAuditUtc $item.ObservedUtc)
        $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($source in $item.Sources) {
            if ($source.Source -cnotin 'SQL','OLAP' -or -not $seen.Add($source.Source) -or $source.Status -notin 'Observed','Partial','Unknown','Error' -or $source.Records -isnot [array]) {throw 'Invalid component source.'}
            if ($source.Status -in 'Unknown','Error' -and $source.Records.Count -ne 0) {throw 'Unavailable component source contains records.'}
            $instances=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
            foreach ($r in $source.Records) {
                if ($r.Component -cne $source.Source -or [string]::IsNullOrWhiteSpace($r.InstanceName) -or -not $instances.Add($r.InstanceName) -or
                    $r.Status -notin 'Observed','Unknown','Error' -or ($r.Status -eq 'Observed' -and -not (Test-SqlAuditBuild $r.RegistryPatchLevel))) {throw 'Invalid component record.'}
            }
        }
        if ($seen.Count -ne 2) {throw 'Missing component source.'}
    }
}
function Export-SqlManiakSqlServerSnapshot {
    [CmdletBinding(SupportsShouldProcess,ConfirmImpact='Low')]
    param([Parameter(Mandatory)][string]$Path,[AllowEmptyCollection()][object[]]$EngineInventory=@(),[AllowEmptyCollection()][object[]]$ComponentInventory=@())
    $full=Resolve-SqlAuditPath -Path $Path -Extension '.json'
    if ([IO.File]::Exists($full)) {throw 'Destination exists.'}
    if ($EngineInventory.Count+$ComponentInventory.Count -eq 0) {throw 'Empty snapshot.'}
    Assert-SqlAuditInventory -EngineInventory $EngineInventory -ComponentInventory $ComponentInventory
    $payload=[ordered]@{SchemaVersion=1;SnapshotId=[guid]::NewGuid().ToString();CreatedUtc=[datetimeoffset]::UtcNow.ToString('o');EngineInventory=$EngineInventory;ComponentInventory=$ComponentInventory}
    $json=ConvertTo-Json -InputObject $payload -Depth 30 -Compress -WarningAction Stop
    $envelope=[ordered]@{Format='SQLManiak.SQLServer.UpdateAudit.Snapshot';SchemaVersion=1;PayloadSha256=(Get-SqlAuditDigest $json);PayloadJson=$json}
    $text=ConvertTo-Json -InputObject $envelope -Depth 4 -Compress
    if ($PSCmdlet.ShouldProcess($full,'Create versioned SQL audit snapshot')) {Write-SqlAuditArtifact -Path $full -Text $text}
}
function Import-SqlManiakSqlServerSnapshot {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path)
    $full=Resolve-SqlAuditPath -Path $Path -Extension '.json'
    $e=ConvertFrom-SqlAuditJson (Read-SqlAuditText -Path $full -MaxBytes 64MB)
    if ($e.Format -cne 'SQLManiak.SQLServer.UpdateAudit.Snapshot' -or $e.SchemaVersion -ne 1 -or $e.PayloadJson -isnot [string] -or
        $e.PayloadSha256 -cnotmatch '^[A-F0-9]{64}$' -or (Get-SqlAuditDigest $e.PayloadJson) -cne $e.PayloadSha256) {throw 'Invalid snapshot or checksum.'}
    $p=ConvertFrom-SqlAuditJson $e.PayloadJson
    Assert-SqlAuditSnapshot $p
    $p
}
function Assert-SqlAuditSnapshot {
    param([object]$Snapshot)
    $id=[guid]::Empty
    if ($Snapshot.SchemaVersion -ne 1 -or -not [guid]::TryParse([string]$Snapshot.SnapshotId,[ref]$id) -or $id -eq [guid]::Empty -or
        $Snapshot.EngineInventory -isnot [array] -or $Snapshot.ComponentInventory -isnot [array] -or $Snapshot.EngineInventory.Count+$Snapshot.ComponentInventory.Count -eq 0) {throw 'Invalid snapshot payload.'}
    [void](ConvertTo-SqlAuditUtc $Snapshot.CreatedUtc)
    Assert-SqlAuditInventory -EngineInventory $Snapshot.EngineInventory -ComponentInventory $Snapshot.ComponentInventory
}
function Compare-SqlManiakSqlServerSnapshot {
    [CmdletBinding()]
    param([Parameter(Mandatory)][psobject]$Before,[Parameter(Mandatory)][psobject]$After)
    Assert-SqlAuditSnapshot $Before;Assert-SqlAuditSnapshot $After
    foreach ($endpoint in @(@($Before.EngineInventory | ForEach-Object RequestedInstance)+@($After.EngineInventory | ForEach-Object RequestedInstance) | Sort-Object -Unique)) {
        $a=@($Before.EngineInventory | Where-Object RequestedInstance -eq $endpoint);$b=@($After.EngineInventory | Where-Object RequestedInstance -eq $endpoint)
        $status='NotComparable';$reason='MissingOrUnconfirmedEngine';$old=$null;$new=$null;$nodeChange='NotAssessed'
        if ($a.Count -eq 1 -and $b.Count -eq 1 -and $a[0].Status -eq 'Observed' -and $b[0].Status -eq 'Observed' -and
            $a[0].ServerName -ieq $b[0].ServerName -and $a[0].InstanceName -ieq $b[0].InstanceName -and
            (ConvertTo-SqlAuditUtc $a[0].ObservedUtc) -le (ConvertTo-SqlAuditUtc $b[0].ObservedUtc)) {
            $old=$a[0].ProductVersion;$new=$b[0].ProductVersion
            $status=if ($old -ceq $new) {'SameObservedBuild'} else {'DifferentObservedBuild'}
            $reason='ComparedEngineProperties'
            $nodeChange=if ($a[0].PhysicalNode -ieq $b[0].PhysicalNode) {'SameObservedNode'} else {'DifferentObservedNode'}
        }
        [pscustomobject]@{Target=$endpoint;Source='RunningEngine';Instance='';ComparisonStatus=$status;BeforeBuild=$old;AfterBuild=$new;Reason=$reason;PhysicalNodeChange=$nodeChange;ComplianceStatus='NotAssessed'}
    }
    foreach ($node in @(@($Before.ComponentInventory | ForEach-Object ComputerName)+@($After.ComponentInventory | ForEach-Object ComputerName) | Sort-Object -Unique)) {
        $a=@($Before.ComponentInventory | Where-Object ComputerName -eq $node);$b=@($After.ComponentInventory | Where-Object ComputerName -eq $node)
        if ($a.Count -ne 1 -or $b.Count -ne 1 -or (ConvertTo-SqlAuditUtc $a[0].ObservedUtc) -gt (ConvertTo-SqlAuditUtc $b[0].ObservedUtc)) {
            [pscustomobject]@{Target=$node;Source='LocalRegistry';Instance='';ComparisonStatus='NotComparable';BeforeBuild=$null;AfterBuild=$null;Reason='MissingOrUnconfirmedNode';PhysicalNodeChange='NotAssessed';ComplianceStatus='NotAssessed'}
            continue
        }
        foreach ($kind in 'SQL','OLAP') {
            $s1=@($a[0].Sources | Where-Object Source -eq $kind)[0];$s2=@($b[0].Sources | Where-Object Source -eq $kind)[0]
            $names=@(@($s1.Records | ForEach-Object InstanceName)+@($s2.Records | ForEach-Object InstanceName) | Sort-Object -Unique)
            if ($names.Count -eq 0) {
                [pscustomobject]@{Target=$node;Source="Registry:$kind";Instance='';ComparisonStatus='NotComparable';BeforeBuild=$null;AfterBuild=$null;Reason='NoPositiveInstanceEvidence';PhysicalNodeChange='NotAssessed';ComplianceStatus='NotAssessed'}
            }
            foreach ($name in $names) {
                $r1=@($s1.Records | Where-Object InstanceName -eq $name);$r2=@($s2.Records | Where-Object InstanceName -eq $name)
                $status='NotComparable';$reason='MissingOrUnconfirmedRegistryRecord';$old=$null;$new=$null
                if ($s1.Status -in 'Observed','Partial' -and $s2.Status -in 'Observed','Partial' -and $r1.Count -eq 1 -and $r2.Count -eq 1 -and
                    $r1[0].Status -eq 'Observed' -and $r2[0].Status -eq 'Observed' -and $r1[0].InstanceId -and $r1[0].InstanceId -ieq $r2[0].InstanceId) {
                    $old=$r1[0].RegistryPatchLevel;$new=$r2[0].RegistryPatchLevel
                    $status=if ($old -ceq $new) {'SameRegistryPatchLevel'} else {'DifferentRegistryPatchLevel'}
                    $reason='ComparedRegistryObservation'
                }
                [pscustomobject]@{Target=$node;Source="Registry:$kind";Instance=$name;ComparisonStatus=$status;BeforeBuild=$old;AfterBuild=$new;Reason=$reason;PhysicalNodeChange='NotAssessed';ComplianceStatus='NotAssessed'}
            }
        }
    }
}
function Get-SqlAuditReportRows {
    param([object[]]$EngineInventory,[object[]]$ComponentInventory,[object[]]$Compliance,[object[]]$FciComparison,[object[]]$SnapshotDelta)
    foreach ($r in $EngineInventory) {
        [pscustomobject]@{Kind='RunningEngine';Target=$r.RequestedInstance;Identity=$r.ServerName;PhysicalNode=$r.PhysicalNode;Status=$r.Status;Build=$r.ProductVersion;Detail=(@($r.ProductLevel,$r.ProductUpdateLevel,$r.ProductBuildType,$r.ProductUpdateReference,$r.Edition) -join ' | ');Reason=$r.Reason}
        [pscustomobject]@{Kind='AGCoverage';Target=$r.RequestedInstance;Identity=$r.ServerName;PhysicalNode=$r.PhysicalNode;Status=$r.AgStatus;Build='';Detail='Local visible rows only';Reason='No topology or health inference'}
        foreach ($ag in $r.AgRows) {[pscustomobject]@{Kind='AGLocal';Target=$r.RequestedInstance;Identity=$ag.GroupName;PhysicalNode=$r.PhysicalNode;Status=$ag.LocalRole;Build='';Detail=$ag.ReplicaServerName;Reason=$ag.OperationalState}}
    }
    foreach ($n in $ComponentInventory) {
        foreach ($s in $n.Sources) {
            [pscustomobject]@{Kind='RegistryCoverage';Target=$n.ComputerName;Identity=$s.Source;PhysicalNode=$n.ComputerName;Status=$s.Status;Build='';Detail='Local registry only';Reason='Not running engine evidence'}
            foreach ($r in $s.Records) {[pscustomobject]@{Kind="Registry:$($s.Source)";Target=$n.ComputerName;Identity=$r.InstanceName;PhysicalNode=$n.ComputerName;Status=$r.Status;Build=$r.RegistryPatchLevel;Detail="$($r.InstanceId) | $($r.RegistryVersion) | $($r.Edition)";Reason='Registry PatchLevel only'}}
        }
    }
    foreach ($r in $Compliance) {[pscustomobject]@{Kind='SuppliedCompliance';Target=$r.Target;Identity=$r.ExpectedServerName;PhysicalNode='';Status=$r.ComplianceStatus;Build=$r.ObservedBuild;Detail=$r.BaselineId;Reason=$r.Reason}}
    foreach ($r in $FciComparison) {[pscustomobject]@{Kind='SuppliedFCI';Target=$r.Cluster;Identity=$r.InstanceName;PhysicalNode="$($r.NodeA) / $($r.NodeB)";Status=$r.ComparisonStatus;Build="$($r.RegistryPatchLevelA) / $($r.RegistryPatchLevelB)";Detail="Running engine: $($r.RunningPhysicalNode) $($r.RunningEngineBuild)";Reason='Declared nodes; not failover readiness'}}
    foreach ($r in $SnapshotDelta) {[pscustomobject]@{Kind='SuppliedDelta';Target=$r.Target;Identity=$r.Instance;PhysicalNode=$r.PhysicalNodeChange;Status=$r.ComparisonStatus;Build="$($r.BeforeBuild) / $($r.AfterBuild)";Detail=$r.Source;Reason=$r.Reason}}
}
function Export-SqlManiakSqlServerReport {
    [CmdletBinding(SupportsShouldProcess,ConfirmImpact='Low')]
    param([Parameter(Mandatory)][string]$Path,[Parameter(Mandatory)][ValidateSet('JSON','CSV','HTML')][string]$Format,
        [AllowEmptyCollection()][object[]]$EngineInventory=@(),[AllowEmptyCollection()][object[]]$ComponentInventory=@(),
        [AllowEmptyCollection()][object[]]$Compliance=@(),[AllowEmptyCollection()][object[]]$FciComparison=@(),[AllowEmptyCollection()][object[]]$SnapshotDelta=@())
    Assert-SqlAuditInventory -EngineInventory $EngineInventory -ComponentInventory $ComponentInventory
    $full=Resolve-SqlAuditPath -Path $Path -Extension (@{JSON='.json';CSV='.csv';HTML='.html'}[$Format])
    if ([IO.File]::Exists($full)) {throw 'Destination exists.'}
    $rows=@(Get-SqlAuditReportRows -EngineInventory $EngineInventory -ComponentInventory $ComponentInventory -Compliance $Compliance -FciComparison $FciComparison -SnapshotDelta $SnapshotDelta)
    if ($rows.Count -eq 0) {throw 'No report rows.'}
    $notice='Read-only evidence. Registry and running engine are separate. Supplied assessments and deltas are not independently linked. No online catalog, installation/removal proof, security certification or failover readiness.'
    if ($Format -eq 'JSON') {$body=ConvertTo-Json -InputObject ([pscustomobject]@{Format='SQLManiak.SQLServer.UpdateAudit.Report';SchemaVersion=1;Notice=$notice;Rows=$rows}) -Depth 8}
    elseif ($Format -eq 'CSV') {
        $safe=@(foreach ($row in $rows) {
            $m=[ordered]@{}
            foreach ($prop in $row.PSObject.Properties) {
                $v=$prop.Value
                if ($v -is [string] -and ($v -match '^\s*[=+\-@]' -or $v -match '^[\t\r\n]')) {$v="'$v"}
                $m[$prop.Name]=$v
            }
            [pscustomobject]$m
        })
        $body=($safe | ConvertTo-Csv -NoTypeInformation) -join [Environment]::NewLine
    } else {
        $b=[Text.StringBuilder]::new()
        [void]$b.AppendLine('<!doctype html><html lang="en"><head><meta charset="utf-8"><title>SQLManiak SQL Server Update Audit</title><style>body{font-family:Segoe UI,Arial,sans-serif;background:#f1f5f9;color:#15293e;margin:24px}main{background:white;padding:22px;border:1px solid #d5dfeb}table{border-collapse:collapse;font-size:13px;width:100%}th,td{border:1px solid #d5dfeb;padding:8px;vertical-align:top;text-align:left}th{background:#173b59;color:white}tr:nth-child(even){background:#f1f5f9}.table{overflow:auto}</style></head><body><main><h1>SQLManiak SQL Server Update Audit</h1>')
        [void]$b.AppendLine('<p>'+[Net.WebUtility]::HtmlEncode($notice)+'</p><div class="table"><table><thead><tr>')
        $columns=@($rows[0].PSObject.Properties.Name)
        foreach ($key in $columns) {[void]$b.Append('<th>'+[Net.WebUtility]::HtmlEncode($key)+'</th>')}
        [void]$b.Append('</tr></thead><tbody>')
        foreach ($r in $rows) {
            [void]$b.Append('<tr>')
            foreach ($key in $columns) {[void]$b.Append('<td>'+[Net.WebUtility]::HtmlEncode([string]$r.$key)+'</td>')}
            [void]$b.Append('</tr>')
        }
        [void]$b.Append('</tbody></table></div></main></body></html>');$body=$b.ToString()
    }
    if ($PSCmdlet.ShouldProcess($full,"Create SQL audit $Format report")) {Write-SqlAuditArtifact -Path $full -Text $body -Bom ($Format -eq 'CSV')}
}
