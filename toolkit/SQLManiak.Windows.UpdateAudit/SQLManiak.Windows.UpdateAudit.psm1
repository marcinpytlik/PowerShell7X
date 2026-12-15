Set-StrictMode -Version Latest

. (Join-Path $PSScriptRoot 'Private/SystemState.ps1')

function Get-UpdateAuditProperty {
    param([object] $Record, [string] $Name)
    if ($null -eq $Record) { return $null }
    $property = $Record.PSObject.Properties[$Name]
    if ($null -ne $property) { return $property.Value }
    return $null
}

function ConvertTo-UpdateAuditDate {
    param([object] $Value)
    # Don't interpret localized strings using the collector's culture.
    $raw = if ($null -eq $Value) { $null } elseif ($Value -is [datetime]) {
        $Value.ToString('o', [cultureinfo]::InvariantCulture)
    } elseif ($Value -is [datetimeoffset]) {
        $Value.ToString('o', [cultureinfo]::InvariantCulture)
    } else { [string] $Value }
    $iso = $null
    $status = 'NotReturned'
    if ($Value -is [datetime] -or $Value -is [datetimeoffset]) {
        $iso = $Value.ToString('yyyy-MM-dd', [cultureinfo]::InvariantCulture)
        $status = 'TypedDate'
    } elseif (-not [string]::IsNullOrWhiteSpace($raw)) {
        $parsed = [datetime]::MinValue
        if ([datetime]::TryParseExact($raw, 'yyyy-MM-dd', [cultureinfo]::InvariantCulture,
                [Globalization.DateTimeStyles]::None, [ref] $parsed)) {
            $iso = $parsed.ToString('yyyy-MM-dd', [cultureinfo]::InvariantCulture)
            $status = 'IsoDate'
        } else { $status = 'RawOnly' }
    }
    [pscustomobject]@{ Raw = $raw; IsoDate = $iso; Status = $status }
}

function New-UpdateAuditSource {
    param([string] $Name, [string] $Status, [string] $Reason = '',
        [AllowEmptyCollection()][object[]] $Records = @(), [Nullable[int]] $TotalAvailable = $null)
    [pscustomobject][ordered]@{
        Source = $Name
        Status = $Status
        Reason = $Reason
        RecordCount = $(if ($Status -in 'Observed','Partial') { $Records.Count } else { $null })
        TotalAvailable = $TotalAvailable
        Records = @($Records)
    }
}

function ConvertTo-UpdateAuditRecord {
    param([string] $Source, [object] $Record)
    $id = $null; $description = $null; $state = $null; $date = $null; $operation = $null; $resultCode = $null; $hresult = $null
    $revision = $null
    switch ($Source) {
        'OperatingSystem' {
            return [pscustomobject][ordered]@{
                ComputerName = Get-UpdateAuditProperty $Record 'CSName'
                Caption = Get-UpdateAuditProperty $Record 'Caption'
                Version = Get-UpdateAuditProperty $Record 'Version'
                BuildNumber = Get-UpdateAuditProperty $Record 'BuildNumber'
                Architecture = Get-UpdateAuditProperty $Record 'OSArchitecture'
            }
        }
        'QFE' {
            $id = Get-UpdateAuditProperty $Record 'HotFixID'
            $description = Get-UpdateAuditProperty $Record 'Description'
            $date = Get-UpdateAuditProperty $Record 'InstalledOn'
            $state = 'ReportedByQFE'
        }
        'DISM' {
            $id = Get-UpdateAuditProperty $Record 'PackageName'
            $description = Get-UpdateAuditProperty $Record 'ReleaseType'
            $date = Get-UpdateAuditProperty $Record 'InstallTime'
            $state = Get-UpdateAuditProperty $Record 'PackageState'
        }
        'WUAHistory' {
            $identity = Get-UpdateAuditProperty $Record 'UpdateIdentity'
            $id = Get-UpdateAuditProperty $identity 'UpdateID'
            $revision = Get-UpdateAuditProperty $identity 'RevisionNumber'
            $description = Get-UpdateAuditProperty $Record 'Title'
            $date = Get-UpdateAuditProperty $Record 'Date'
            $operation = Get-UpdateAuditProperty $Record 'Operation'
            $resultCode = Get-UpdateAuditProperty $Record 'ResultCode'
            $hresult = Get-UpdateAuditProperty $Record 'HResult'
            $state = 'HistoricalEvent'
        }
        default { throw 'Unsupported source.' }
    }
    $normalizedDate = ConvertTo-UpdateAuditDate $date
    # KB in a package name/title is a hint, not an asserted common identity.
    $kb = @([regex]::Matches("$id $description", '(?i)\bKB\d+\b') | ForEach-Object { $_.Value.ToUpperInvariant() } | Sort-Object -Unique)
    [pscustomobject][ordered]@{
        Id = [string] $id
        Description = [string] $description
        State = [string] $state
        KB = $kb
        DateRaw = $normalizedDate.Raw
        DateIso = $normalizedDate.IsoDate
        DateStatus = $normalizedDate.Status
        Operation = $operation
        ResultCode = $resultCode
        HResult = $hresult
        Revision = $revision
    }
}

function Invoke-UpdateAuditSource {
    param([string] $Name, [scriptblock] $Read)
    try {
        $raw = @(& $Read)
        $rows = @(foreach ($record in $raw) { ConvertTo-UpdateAuditRecord -Source $Name -Record $record })
        New-UpdateAuditSource -Name $Name -Status Observed -Records $rows
    } catch {
        $reason = if ($_.CategoryInfo.Category -eq 'PermissionDenied') { 'AccessDenied' } else { 'ReadFailed' }
        New-UpdateAuditSource -Name $Name -Status Error -Reason $reason
    }
}

function Get-UpdateAuditWuaHistory {
    param([int] $Limit)
    try {
        # QueryHistory reads the local history; no Search, download or install.
        $session = New-Object -ComObject Microsoft.Update.Session -ErrorAction Stop
        $searcher = $session.CreateUpdateSearcher()
        $total = [int] $searcher.GetTotalHistoryCount()
        if ($total -lt 0) { throw 'Invalid history count.' }
        $count = [Math]::Min($total, $Limit)
        $rows = @()
        if ($count -gt 0) {
            $history = $searcher.QueryHistory(0, $count)
            $rows = @(for ($i = 0; $i -lt $history.Count; $i++) {
                ConvertTo-UpdateAuditRecord -Source WUAHistory -Record $history.Item($i)
            })
        }
        $status = if ($rows.Count -eq $total) { 'Observed' } else { 'Partial' }
        $reason = if ($status -eq 'Partial') { 'LimitedOrChangedHistory' } else { '' }
        New-UpdateAuditSource -Name WUAHistory -Status $status -Reason $reason -Records $rows -TotalAvailable $total
    } catch {
        $reason = if ($_.CategoryInfo.Category -eq 'PermissionDenied') { 'AccessDenied' } else { 'ReadFailed' }
        New-UpdateAuditSource -Name WUAHistory -Status Error -Reason $reason
    }
}

function Get-SqlManiakWindowsUpdateInventory {
    <#
    .SYNOPSIS
    Collects read-only Windows update evidence with explicit target scope.
    .DESCRIPTION
    Local: OS and QFE, optional DISM, WUA history and local system state. Remote: OS/QFE via caller-owned CimSession. No session creation, scanning or update actions.
    #>
    [CmdletBinding(DefaultParameterSetName='Local')]
    param(
        [Parameter(Mandatory, ParameterSetName='Local')][switch] $Local,
        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName='Remote')]
        [ValidateNotNullOrEmpty()][Microsoft.Management.Infrastructure.CimSession[]] $CimSession,
        [Parameter(ParameterSetName='Local')][switch] $IncludePackages,
        [Parameter(ParameterSetName='Local')][switch] $IncludeHistory,
        [Parameter(ParameterSetName='Local')][switch] $IncludeSystemState,
        [Parameter(ParameterSetName='Local')][ValidateRange(1,10000)][int] $HistoryLimit = 200,
        [ValidateRange(1,300)][int] $OperationTimeoutSec = 30
    )
    process {
        if ($PSCmdlet.ParameterSetName -eq 'Local' -and -not $Local) { throw 'Specify -Local explicitly.' }
        if (-not $IsWindows) { throw 'Live inventory requires PowerShell 7.x on Windows.' }
        $targets = @($null)
        if ($PSCmdlet.ParameterSetName -eq 'Remote') { $targets = @($CimSession) }
        foreach ($target in $targets) {
            $started = [datetimeoffset]::UtcNow.ToString('o')
            $cimArgs = @{ ErrorAction = 'Stop'; OperationTimeoutSec = $OperationTimeoutSec }
            $name = $env:COMPUTERNAME
            if ($null -ne $target) { $name = $target.ComputerName; $cimArgs.CimSession = $target }
            $os = Invoke-UpdateAuditSource -Name OperatingSystem -Read { Get-CimInstance -ClassName Win32_OperatingSystem @cimArgs }
            $qfe = Invoke-UpdateAuditSource -Name QFE -Read { Get-CimInstance -ClassName Win32_QuickFixEngineering @cimArgs }
            $packages = if ($IncludePackages -and $null -eq $target) {
                Invoke-UpdateAuditSource -Name DISM -Read { Get-WindowsPackage -Online -ErrorAction Stop }
            } else { New-UpdateAuditSource -Name DISM -Status NotRequested }
            $history = if ($IncludeHistory -and $null -eq $target) {
                Get-UpdateAuditWuaHistory -Limit $HistoryLimit
            } else { New-UpdateAuditSource -Name WUAHistory -Status NotRequested }
            $sources = @($os,$qfe,$packages,$history)
            if ($IncludeSystemState -and $null -eq $target) {
                try { $sources += Get-UpdateAuditSystemState -OperationTimeoutSec $OperationTimeoutSec }
                catch { $sources += New-UpdateAuditSource -Name SystemState -Status Error -Reason ReadFailed }
            }
            [pscustomobject][ordered]@{
                SchemaVersion = 1
                ComputerName = $name
                StartedUtc = $started
                CompletedUtc = [datetimeoffset]::UtcNow.ToString('o')
                Sources = $sources
                ComplianceStatus = 'NotAssessed'
            }
        }
    }
}

function Protect-UpdateAuditCsvValue {
    param([object] $Value)
    if ($Value -is [string] -and $Value -match '^[\s\u0000-\u001f]*[=+\-@]') { return "'$Value" }
    if ($Value -is [string] -and $Value -match '^[\t\r\n]') { return "'$Value" }
    return $Value
}

function Export-SqlManiakWindowsUpdateReport {
    <#
    .SYNOPSIS
    Exports supplied snapshots; no network calls, no overwrite.
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='Low')]
    param(
        [Parameter(Mandatory,ValueFromPipeline)][psobject[]] $Inventory,
        [Parameter(Mandatory)][ValidateSet('JSON','CSV')][string] $Format,
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string] $Path
    )
    begin { $snapshots = [System.Collections.Generic.List[object]]::new() }
    process {
        foreach ($snapshot in $Inventory) {
            if ($snapshot.SchemaVersion -ne 1 -or $null -eq $snapshot.Sources) { throw 'Expected schema version 1 snapshot.' }
            $snapshots.Add($snapshot)
        }
    }
    end {
        if (-not [IO.Path]::IsPathFullyQualified($Path) -or $Path.StartsWith('\\') -or
            [IO.Path]::GetExtension($Path) -ine ".$($Format.ToLowerInvariant())") { throw 'Specify an absolute local path with the matching extension.' }
        if ($IsWindows -and $Path.Substring(2).Contains(':')) { throw 'Alternate data streams are not supported.' }
        $fullPath = [IO.Path]::GetFullPath($Path)
        $parent = [IO.Path]::GetDirectoryName($fullPath)
        if (-not [IO.Directory]::Exists($parent)) { throw 'Destination directory must already exist.' }
        if ([IO.File]::Exists($fullPath)) { throw 'Destination already exists.' }
        if ($Format -eq 'JSON') {
            $content = ConvertTo-Json -InputObject @($snapshots.ToArray()) -Depth 15
        } else {
            $flat = @(foreach ($snapshot in $snapshots) {
                foreach ($source in $snapshot.Sources) {
                    $rows = @($null) + @($source.Records)
                    foreach ($record in $rows) {
                        $row = [ordered]@{
                            ComputerName = $snapshot.ComputerName; CompletedUtc = $snapshot.CompletedUtc
                            Source = $source.Source; Status = $source.Status; Reason = $source.Reason
                            RecordCount = $source.RecordCount; TotalAvailable = $source.TotalAvailable
                            RowType = $(if ($null -eq $record) { 'SourceSummary' } else { 'Record' })
                            Id = Get-UpdateAuditProperty $record 'Id'; Description = Get-UpdateAuditProperty $record 'Description'
                            State = Get-UpdateAuditProperty $record 'State'; KB = (@(Get-UpdateAuditProperty $record 'KB') -join ';')
                            DateRaw = Get-UpdateAuditProperty $record 'DateRaw'; DateIso = Get-UpdateAuditProperty $record 'DateIso'
                            DateStatus = Get-UpdateAuditProperty $record 'DateStatus'; Operation = Get-UpdateAuditProperty $record 'Operation'
                            ResultCode = Get-UpdateAuditProperty $record 'ResultCode'; HResult = Get-UpdateAuditProperty $record 'HResult'
                            Revision = Get-UpdateAuditProperty $record 'Revision'; OSVersion = Get-UpdateAuditProperty $record 'Version'
                            OSCaption = Get-UpdateAuditProperty $record 'Caption'; OSBuild = Get-UpdateAuditProperty $record 'BuildNumber'
                            OSArchitecture = Get-UpdateAuditProperty $record 'Architecture'; ObservedComputerName = Get-UpdateAuditProperty $record 'ComputerName'
                            StateObservedUtc = Get-UpdateAuditProperty $record 'ObservedUtc'
                            RegistryBuildNumber = Get-UpdateAuditProperty $record 'RegistryBuildNumber'; UBR = Get-UpdateAuditProperty $record 'UBR'
                            FullBuild = Get-UpdateAuditProperty $record 'FullBuild'; BuildStatus = Get-UpdateAuditProperty $record 'BuildStatus'
                            LastBootUtc = Get-UpdateAuditProperty $record 'LastBootUtc'; UptimeSeconds = Get-UpdateAuditProperty $record 'UptimeSeconds'
                            BootStatus = Get-UpdateAuditProperty $record 'BootStatus'; RebootAssessment = Get-UpdateAuditProperty $record 'RebootAssessment'
                            CBSRebootPending = Get-UpdateAuditProperty $record 'CBSRebootPending'
                            WindowsUpdateRebootRequired = Get-UpdateAuditProperty $record 'WindowsUpdateRebootRequired'
                            PendingFileRenameOperations = Get-UpdateAuditProperty $record 'PendingFileRenameOperations'
                            PendingFileRenameOperations2 = Get-UpdateAuditProperty $record 'PendingFileRenameOperations2'
                            WuaRebootRequired = Get-UpdateAuditProperty $record 'WuaRebootRequired'
                        }
                        foreach ($key in @($row.Keys)) { $row[$key] = Protect-UpdateAuditCsvValue $row[$key] }
                        [pscustomobject] $row
                    }
                }
            })
            $content = ($flat | ConvertTo-Csv -NoTypeInformation) -join [Environment]::NewLine
        }
        if ($PSCmdlet.ShouldProcess($fullPath, "Create $Format update audit report")) {
            $bytes = [Text.UTF8Encoding]::new($false).GetBytes($content + [Environment]::NewLine)
            $stream = [IO.File]::Open($fullPath, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
            try { $stream.Write($bytes, 0, $bytes.Length) } finally { $stream.Dispose() }
            Get-Item -LiteralPath $fullPath
        }
    }
}

Export-ModuleMember -Function Get-SqlManiakWindowsUpdateInventory,Export-SqlManiakWindowsUpdateReport
