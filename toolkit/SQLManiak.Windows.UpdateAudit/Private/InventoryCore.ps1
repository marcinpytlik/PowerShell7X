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

function Get-UpdateAuditTargetInventory {
    param([object] $TargetCimSession, [bool] $IncludePackages, [bool] $IncludeHistory,
        [bool] $IncludeSystemState, [int] $HistoryLimit, [int] $OperationTimeoutSec)
    $target = $TargetCimSession
    $started = [datetimeoffset]::UtcNow.ToString('o')
    $cimArgs = @{ ErrorAction = 'Stop'; OperationTimeoutSec = $OperationTimeoutSec }
    $name = $env:COMPUTERNAME
    if ($null -ne $target) { $name = $null; $cimArgs.CimSession = $target }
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
    if ($null -ne $target -and $os.Status -eq 'Observed' -and $os.Records.Count -eq 1) {
        $reported = Get-UpdateAuditProperty $os.Records[0] 'ComputerName'
        if ($reported -is [string] -and -not [string]::IsNullOrWhiteSpace($reported)) { $name = $reported }
    }
    $inventory = [pscustomobject][ordered]@{
        SchemaVersion = 1
        ComputerName = $name
        StartedUtc = $started
        CompletedUtc = [datetimeoffset]::UtcNow.ToString('o')
        Sources = $sources
        ComplianceStatus = 'NotAssessed'
    }
    if ($null -ne $target) { $inventory | Add-Member -NotePropertyName RequestedComputerName -NotePropertyValue $target.ComputerName }
    $inventory
}
