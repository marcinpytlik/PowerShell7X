# WU-02A: local, read-only, scoped system state evidence.
function Open-UpdateAuditLocalMachine {
    $view = if ([Environment]::Is64BitOperatingSystem) {
        [Microsoft.Win32.RegistryView]::Registry64
    } else { [Microsoft.Win32.RegistryView]::Registry32 }
    [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, $view)
}

function Get-UpdateAuditBuildRegistry {
    $base = $null; $key = $null
    try {
        $base = Open-UpdateAuditLocalMachine
        $key = $base.OpenSubKey('SOFTWARE\Microsoft\Windows NT\CurrentVersion', $false)
        if ($null -eq $key) { throw 'Registry key unavailable.' }
        $build = $key.GetValue('CurrentBuildNumber')
        $ubr = $key.GetValue('UBR')
        if ($null -eq $ubr -or $key.GetValueKind('UBR') -ne [Microsoft.Win32.RegistryValueKind]::DWord -or
            $ubr -isnot [int] -or $ubr -lt 0 -or $build -isnot [string] -or $build -notmatch '^[0-9]+$') {
            return [pscustomobject]@{ Status='Unknown'; Build=$null; UBR=$null }
        }
        [pscustomobject]@{ Status='Observed'; Build=$build; UBR=$ubr }
    } catch { [pscustomobject]@{ Status='Unknown'; Build=$null; UBR=$null } }
    finally {
        if ($null -ne $key) { $key.Dispose() }
        if ($null -ne $base) { $base.Dispose() }
    }
}

function Get-UpdateAuditRegistryKeySignal {
    param([string] $ParentPath, [string] $Name)
    $base = $null; $parent = $null
    try {
        $base = Open-UpdateAuditLocalMachine
        $parent = $base.OpenSubKey($ParentPath, $false)
        if ($null -eq $parent) { return 'Unknown' }
        if ($parent.GetSubKeyNames() -contains $Name) { 'Observed' } else { 'NotObserved' }
    } catch { 'Unknown' }
    finally {
        if ($null -ne $parent) { $parent.Dispose() }
        if ($null -ne $base) { $base.Dispose() }
    }
}

function ConvertTo-UpdateAuditRenameSignal {
    param([object] $Value, [bool] $Present, [bool] $IsMultiString)
    if (-not $Present) { return 'NotObserved' }
    if (-not $IsMultiString -or $Value -isnot [string[]]) { return 'Unknown' }
    # Windows may encode an empty destination for a pending deletion. Only a
    # nonempty element is a signal; no file paths are retained or exported.
    foreach ($item in $Value) {
        if (-not [string]::IsNullOrWhiteSpace($item)) { return 'Observed' }
    }
    return 'NotObserved'
}

function Get-UpdateAuditFileRenameSignal {
    param([string] $Name)
    $base = $null; $key = $null
    try {
        $base = Open-UpdateAuditLocalMachine
        $key = $base.OpenSubKey('SYSTEM\CurrentControlSet\Control\Session Manager', $false)
        if ($null -eq $key) { return 'Unknown' }
        if ($key.GetValueNames() -notcontains $Name) { return 'NotObserved' }
        $isMulti = $key.GetValueKind($Name) -eq [Microsoft.Win32.RegistryValueKind]::MultiString
        # Preserve the typed array, including empty arrays; don't send it through a pipeline.
        $value = $key.GetValue($Name)
        ConvertTo-UpdateAuditRenameSignal -Value $value -Present $true -IsMultiString $isMulti
    } catch { 'Unknown' }
    finally {
        if ($null -ne $key) { $key.Dispose() }
        if ($null -ne $base) { $base.Dispose() }
    }
}

function Get-UpdateAuditWuaRebootSignal {
    try {
        $systemInfo = New-Object -ComObject Microsoft.Update.SystemInfo -ErrorAction Stop
        $value = $systemInfo.RebootRequired
        if ($value -isnot [bool]) { return 'Unknown' }
        if ($value) { 'Observed' } else { 'NotObserved' }
    } catch { 'Unknown' }
}

function ConvertTo-UpdateAuditSystemState {
    param([object] $OsRecord, [object] $RegistryBuild, [object] $Signals,
        [datetimeoffset] $ObservedUtc, [TimeZoneInfo] $LocalTimeZone)
    $cimBuild = Get-UpdateAuditProperty $OsRecord 'BuildNumber'
    $build = if ($null -ne $cimBuild -and ([string] $cimBuild) -match '^[0-9]+$') { [string] $cimBuild } else { $null }
    $registryBuildNumber = Get-UpdateAuditProperty $RegistryBuild 'Build'
    $ubr = Get-UpdateAuditProperty $RegistryBuild 'UBR'
    $fullBuild = $null; $buildStatus = 'Unknown'
    if ((Get-UpdateAuditProperty $RegistryBuild 'Status') -eq 'Observed' -and
        $registryBuildNumber -is [string] -and $registryBuildNumber -match '^[0-9]+$' -and
        $ubr -is [int] -and $ubr -ge 0 -and $null -ne $build) {
        if ($registryBuildNumber -ceq $build) {
            $fullBuild = "$build.$ubr"; $buildStatus = 'Observed'
        } else { $buildStatus = 'Conflict' }
    }
    $rawBoot = Get-UpdateAuditProperty $OsRecord 'LastBootUpTime'
    $bootUtc = $null; $uptime = $null; $bootStatus = 'Unknown'
    try {
        if ($rawBoot -is [datetimeoffset]) { $bootUtc = $rawBoot.ToUniversalTime() }
        elseif ($rawBoot -is [datetime]) {
            if ($rawBoot.Kind -eq [DateTimeKind]::Utc) { $bootUtc = [datetimeoffset] $rawBoot }
            else {
                # Local CIM read on the target: reject ambiguous or invalid wall clock values.
                $wall = [datetime]::SpecifyKind($rawBoot, [DateTimeKind]::Unspecified)
                if (-not $LocalTimeZone.IsAmbiguousTime($wall) -and -not $LocalTimeZone.IsInvalidTime($wall)) {
                    $bootUtc = [datetimeoffset] ([TimeZoneInfo]::ConvertTimeToUtc($wall, $LocalTimeZone))
                }
            }
        }
        if ($null -ne $bootUtc -and $bootUtc -le $ObservedUtc) {
            $uptime = [long][Math]::Floor(($ObservedUtc - $bootUtc).TotalSeconds)
            $bootStatus = 'Observed'
        } else { $bootUtc = $null }
    } catch { $bootUtc = $null; $uptime = $null; $bootStatus = 'Unknown' }
    $signalNames = @('CBSRebootPending','WindowsUpdateRebootRequired','PendingFileRenameOperations','PendingFileRenameOperations2','WuaRebootRequired')
    $signalsOut = [ordered]@{}
    foreach ($signalName in $signalNames) {
        $value = Get-UpdateAuditProperty $Signals $signalName
        $signalsOut[$signalName] = if ($value -in 'Observed','NotObserved') { [string] $value } else { 'Unknown' }
    }
    $signalValues = @($signalsOut.Values)
    $assessment = if ($signalValues -contains 'Observed') { 'SignalObserved' }
        elseif ($signalValues -contains 'Unknown') { 'Unknown' }
        else { 'NoSelectedSignalObserved' }
    $record = [pscustomobject][ordered]@{
        ObservedUtc = $ObservedUtc.ToUniversalTime().ToString('o')
        BuildNumber = $build
        RegistryBuildNumber = $registryBuildNumber
        UBR = $ubr
        FullBuild = $fullBuild
        BuildStatus = $buildStatus
        LastBootUtc = $(if ($null -ne $bootUtc) { $bootUtc.ToString('o') } else { $null })
        UptimeSeconds = $uptime
        BootStatus = $bootStatus
        RebootAssessment = $assessment
        CBSRebootPending = $signalsOut.CBSRebootPending
        WindowsUpdateRebootRequired = $signalsOut.WindowsUpdateRebootRequired
        PendingFileRenameOperations = $signalsOut.PendingFileRenameOperations
        PendingFileRenameOperations2 = $signalsOut.PendingFileRenameOperations2
        WuaRebootRequired = $signalsOut.WuaRebootRequired
    }
    $status = if ($buildStatus -eq 'Observed' -and $bootStatus -eq 'Observed' -and $signalValues -notcontains 'Unknown') { 'Observed' } else { 'Partial' }
    $reason = if ($status -eq 'Partial') { 'OneOrMoreFieldsUnknownOrConflicting' } else { '' }
    New-UpdateAuditSource -Name SystemState -Status $status -Reason $reason -Records @($record)
}

function Get-UpdateAuditSystemState {
    param([int] $OperationTimeoutSec)
    $os = $null
    try {
        $records = @(Get-CimInstance -ClassName Win32_OperatingSystem -OperationTimeoutSec $OperationTimeoutSec -ErrorAction Stop)
        if ($records.Count -eq 1) { $os = $records[0] }
    } catch { $os = $null }
    $observedUtc = [datetimeoffset]::UtcNow
    $registryBuild = Get-UpdateAuditBuildRegistry
    $signals = [pscustomobject]@{
        CBSRebootPending = Get-UpdateAuditRegistryKeySignal -ParentPath 'SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing' -Name 'RebootPending'
        WindowsUpdateRebootRequired = Get-UpdateAuditRegistryKeySignal -ParentPath 'SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update' -Name 'RebootRequired'
        PendingFileRenameOperations = Get-UpdateAuditFileRenameSignal -Name 'PendingFileRenameOperations'
        PendingFileRenameOperations2 = Get-UpdateAuditFileRenameSignal -Name 'PendingFileRenameOperations2'
        WuaRebootRequired = Get-UpdateAuditWuaRebootSignal
    }
    ConvertTo-UpdateAuditSystemState -OsRecord $os -RegistryBuild $registryBuild -Signals $signals -ObservedUtc $observedUtc -LocalTimeZone ([TimeZoneInfo]::Local)
}
