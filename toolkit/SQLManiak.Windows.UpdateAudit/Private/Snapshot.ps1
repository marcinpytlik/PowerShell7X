function Get-UpdateAuditSnapshotKey {
    param([object] $Inventory)
    $requested = Get-UpdateAuditProperty $Inventory 'RequestedComputerName'
    if ($requested -is [string] -and -not [string]::IsNullOrWhiteSpace($requested)) { return $requested }
    $name = Get-UpdateAuditProperty $Inventory 'ComputerName'
    if ($name -isnot [string] -or [string]::IsNullOrWhiteSpace($name)) { throw 'Snapshot target identity is missing.' }
    return $name
}

function Assert-UpdateAuditSnapshotInventory {
    param([object[]] $Inventory)
    if ($Inventory.Count -eq 0) { throw 'Snapshot inventory is empty.' }
    $targets = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($item in $Inventory) {
        if ($null -eq $item -or $item.SchemaVersion -ne 1 -or $item.ComplianceStatus -cne 'NotAssessed') { throw 'Invalid inventory schema or compliance status.' }
        $key = Get-UpdateAuditSnapshotKey $item
        if (-not $targets.Add($key)) { throw 'Duplicate snapshot target.' }
        $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($source in $item.Sources) {
            if ($source.Source -cnotin 'OperatingSystem','QFE','DISM','WUAHistory','SystemState' -or -not $seen.Add($source.Source)) { throw 'Unknown or duplicate source.' }
            if ($source.Records -isnot [array]) { throw 'Invalid source record array.' }
            if ($source.Status -cin 'Observed','Partial') {
                if ($source.RecordCount -isnot [int] -and $source.RecordCount -isnot [long]) { throw 'Invalid source record count type.' }
                if ($source.RecordCount -ne $source.Records.Count -or $source.Records -contains $null) { throw 'Source record count mismatch.' }
            } elseif ($source.Status -cin 'Error','NotRequested') {
                if ($null -ne $source.RecordCount -or $source.Records.Count -ne 0) { throw 'Invalid unavailable source.' }
            } else { throw 'Unknown source status.' }
        }
        foreach ($required in 'OperatingSystem','QFE','DISM','WUAHistory') {
            if (-not $seen.Contains($required)) { throw 'Required source missing.' }
        }
    }
}

function Get-UpdateAuditSnapshotDigest {
    param([string] $Payload)
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($Payload)))
}

function ConvertFrom-UpdateAuditSnapshotJson {
    param([string] $Json)
    $options = @{ InputObject=$Json; Depth=40; ErrorAction='Stop' }
    if ((Get-Command ConvertFrom-Json).Parameters.ContainsKey('DateKind')) { $options.DateKind='String' }
    ConvertFrom-Json @options
}

function Resolve-UpdateAuditSnapshotPath {
    param([string] $Path)
    if (-not [IO.Path]::IsPathFullyQualified($Path) -or $Path.StartsWith('\\') -or $Path.StartsWith('//') -or
        [IO.Path]::GetExtension($Path) -ine '.json') { throw 'Specify an absolute local JSON path.' }
    if ($IsWindows -and $Path.Substring(2).Contains(':')) { throw 'Alternate data streams are not supported.' }
    $full = [IO.Path]::GetFullPath($Path)
    if (-not [IO.Directory]::Exists([IO.Path]::GetDirectoryName($full))) { throw 'Parent directory must exist.' }
    return $full
}

function Assert-UpdateAuditSnapshotPayload {
    param([object] $Payload)
    $id = [guid]::Empty
    if ($null -eq $Payload -or $Payload.FormatVersion -ne 1 -or
        -not [guid]::TryParse([string]$Payload.SnapshotId,[ref]$id) -or $id -eq [guid]::Empty -or
        $null -eq $Payload.CreatedUtc -or $Payload.Inventory -isnot [array]) { throw 'Invalid snapshot payload.' }
    try { [void][datetimeoffset]$Payload.CreatedUtc } catch { throw 'Invalid snapshot creation time.' }
    Assert-UpdateAuditSnapshotInventory -Inventory $Payload.Inventory
}

function Export-SqlManiakWindowsUpdateSnapshot {
    <#
    .SYNOPSIS
    Creates a versioned, checksummed evidence snapshot without overwriting.
    #>
    [CmdletBinding(SupportsShouldProcess,ConfirmImpact='Low')]
    param(
        [Parameter(Mandatory,ValueFromPipeline)][psobject[]] $Inventory,
        [Parameter(Mandatory)][string] $Path
    )
    begin { $items = [System.Collections.Generic.List[object]]::new() }
    process { foreach ($item in $Inventory) { $items.Add($item) } }
    end {
        $full = Resolve-UpdateAuditSnapshotPath $Path
        if ([IO.File]::Exists($full)) { throw 'Destination already exists.' }
        $payload = [pscustomobject][ordered]@{
            FormatVersion=1; SnapshotId=[guid]::NewGuid().ToString()
            CreatedUtc=[datetimeoffset]::UtcNow.ToString('o'); Inventory=$items.ToArray()
        }
        Assert-UpdateAuditSnapshotPayload $payload
        $json = ConvertTo-Json -InputObject $payload -Depth 30 -Compress -WarningAction Stop
        $envelope = [ordered]@{
            Format='SQLManiak.Windows.UpdateAudit.Snapshot'; FormatVersion=1
            PayloadSha256=Get-UpdateAuditSnapshotDigest $json; PayloadJson=$json
        }
        $bytes = [Text.UTF8Encoding]::new($false).GetBytes((ConvertTo-Json -InputObject $envelope -Depth 4 -Compress))
        if ($bytes.Length -gt 64MB) { throw 'Snapshot exceeds 64 MiB.' }
        if ($PSCmdlet.ShouldProcess($full,'Create versioned update snapshot')) {
            $stream = [IO.File]::Open($full,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
            try { $stream.Write($bytes,0,$bytes.Length) } finally { $stream.Dispose() }
            Get-Item -LiteralPath $full
        }
    }
}

function Import-SqlManiakWindowsUpdateSnapshot {
    <#
    .SYNOPSIS
    Reads and validates a local snapshot, including its payload checksum.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string] $Path)
    $full = Resolve-UpdateAuditSnapshotPath $Path
    $stream = [IO.File]::Open($full,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
    try {
        if ($stream.Length -le 0 -or $stream.Length -gt 64MB) { throw 'Invalid snapshot size.' }
        $reader = [IO.StreamReader]::new($stream,[Text.UTF8Encoding]::new($false,$true),$false)
        try { $json = $reader.ReadToEnd() } finally { $reader.Dispose() }
    } finally { $stream.Dispose() }
    $envelope = ConvertFrom-UpdateAuditSnapshotJson $json
    if ($envelope.Format -cne 'SQLManiak.Windows.UpdateAudit.Snapshot' -or $envelope.FormatVersion -ne 1 -or
        $envelope.PayloadJson -isnot [string] -or $envelope.PayloadSha256 -cnotmatch '^[0-9A-F]{64}$' -or
        (Get-UpdateAuditSnapshotDigest $envelope.PayloadJson) -cne $envelope.PayloadSha256) { throw 'Invalid snapshot format or checksum.' }
    $payload = ConvertFrom-UpdateAuditSnapshotJson $envelope.PayloadJson
    Assert-UpdateAuditSnapshotPayload $payload
    $payload
}

function New-UpdateAuditDelta {
    param($Target,$Source,$Change,$Id=$null,$BeforeValue=$null,$AfterValue=$null,$Reason=$null)
    [pscustomobject][ordered]@{Target=$Target;Source=$Source;Change=$Change;Id=$Id;BeforeValue=$BeforeValue;AfterValue=$AfterValue;Reason=$Reason;ComplianceStatus='NotAssessed'}
}

function Get-UpdateAuditRecordMap {
    param([object] $Source)
    $map = [System.Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($record in $Source.Records) {
        $id = Get-UpdateAuditProperty $record 'Id'
        $state = Get-UpdateAuditProperty $record 'State'
        if ($id -isnot [string] -or [string]::IsNullOrWhiteSpace($id) -or $state -isnot [string] -or [string]::IsNullOrWhiteSpace($state)) { throw 'Record identity or state missing.' }
        if ($map.ContainsKey($id)) { throw 'Duplicate record identity.' }
        $map.Add($id,$state)
    }
    return ,$map
}

function Compare-SqlManiakWindowsUpdateSnapshot {
    <#
    .SYNOPSIS
    Compares observed QFE IDs, DISM package states and known full builds.
    .DESCRIPTION
    Observation differences are not installation, removal or compliance decisions.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][psobject] $Before,[Parameter(Mandatory)][psobject] $After)
    Assert-UpdateAuditSnapshotPayload $Before
    Assert-UpdateAuditSnapshotPayload $After
    $left = [System.Collections.Generic.Dictionary[string,object]]::new([StringComparer]::OrdinalIgnoreCase)
    $right = [System.Collections.Generic.Dictionary[string,object]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($item in $Before.Inventory) { $left[(Get-UpdateAuditSnapshotKey $item)] = $item }
    foreach ($item in $After.Inventory) { $right[(Get-UpdateAuditSnapshotKey $item)] = $item }
    foreach ($key in @(@($left.Keys) + @($right.Keys) | Sort-Object -Unique)) {
        if (-not $left.ContainsKey($key)) { New-UpdateAuditDelta $key Target TargetOnlyAfter; continue }
        if (-not $right.ContainsKey($key)) { New-UpdateAuditDelta $key Target TargetOnlyBefore; continue }
        $a = $left[$key]; $b = $right[$key]
        if ([string]::IsNullOrWhiteSpace($a.ComputerName) -or [string]::IsNullOrWhiteSpace($b.ComputerName) -or $a.ComputerName -ine $b.ComputerName) {
            New-UpdateAuditDelta $key Target NotComparable -Reason IdentityUnconfirmed; continue
        }
        try {
            if ($null -eq $a.CompletedUtc -or $null -eq $b.CompletedUtc) { throw 'Missing time.' }
            $at = [datetimeoffset]$a.CompletedUtc; $bt = [datetimeoffset]$b.CompletedUtc
            if ($bt -lt $at) { throw 'Reverse time.' }
        } catch { New-UpdateAuditDelta $key Target NotComparable -Reason InvalidObservationOrder; continue }
        foreach ($sourceName in 'QFE','DISM','SystemState') {
            $s1 = @($a.Sources | Where-Object Source -CEQ $sourceName)
            $s2 = @($b.Sources | Where-Object Source -CEQ $sourceName)
            if ($s1.Count -ne 1 -or $s2.Count -ne 1) { New-UpdateAuditDelta $key $sourceName NotComparable -Reason SourceMissing; continue }
            $s1 = $s1[0]; $s2 = $s2[0]
            if ($sourceName -eq 'SystemState') {
                if ($s1.Status -notin 'Observed','Partial' -or $s2.Status -notin 'Observed','Partial' -or $s1.Records.Count -ne 1 -or $s2.Records.Count -ne 1) {
                    New-UpdateAuditDelta $key $sourceName NotComparable -Reason BuildUnavailable; continue
                }
                $r1=$s1.Records[0]; $r2=$s2.Records[0]
                $v1=Get-UpdateAuditProperty $r1 'FullBuild'; $v2=Get-UpdateAuditProperty $r2 'FullBuild'
                if ((Get-UpdateAuditProperty $r1 'BuildStatus') -ne 'Observed' -or (Get-UpdateAuditProperty $r2 'BuildStatus') -ne 'Observed' -or $v1 -notmatch '^\d+\.\d+$' -or $v2 -notmatch '^\d+\.\d+$') {
                    New-UpdateAuditDelta $key $sourceName NotComparable -Reason BuildUnavailable; continue
                }
                $change=if ($v1 -eq $v2) {'NoChange'} else {'BuildChanged'}
                New-UpdateAuditDelta $key $sourceName $change FullBuild $v1 $v2
                continue
            }
            if ($s1.Status -ne 'Observed' -or $s2.Status -ne 'Observed') {
                New-UpdateAuditDelta $key $sourceName NotComparable -BeforeValue $s1.Status -AfterValue $s2.Status -Reason IncompleteSource; continue
            }
            try { $m1=Get-UpdateAuditRecordMap $s1; $m2=Get-UpdateAuditRecordMap $s2 }
            catch { New-UpdateAuditDelta $key $sourceName NotComparable -Reason AmbiguousRecords; continue }
            $changed=$false
            foreach ($id in @(@($m1.Keys) + @($m2.Keys) | Sort-Object -Unique)) {
                if (-not $m1.ContainsKey($id)) { New-UpdateAuditDelta $key $sourceName NewlyObserved $id $null $m2[$id]; $changed=$true }
                elseif (-not $m2.ContainsKey($id)) { New-UpdateAuditDelta $key $sourceName NoLongerObserved $id $m1[$id] $null; $changed=$true }
                elseif ($m1[$id] -ine $m2[$id]) { New-UpdateAuditDelta $key $sourceName StateChanged $id $m1[$id] $m2[$id]; $changed=$true }
            }
            if (-not $changed) { New-UpdateAuditDelta $key $sourceName NoChange }
        }
    }
}
