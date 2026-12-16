# WU-02B: trusted local worker files are sent in memory to a caller-owned session.
# No arbitrary user-provided script, module installation, session creation or closure.
$script:UpdateAuditRemoteWorker = {
    param([string] $CoreSource, [string] $StateSource, [bool] $Packages, [bool] $History,
        [bool] $SystemState, [int] $Limit, [int] $Timeout)
    & {
        param([string] $Core, [string] $State, [bool] $Packages, [bool] $History,
            [bool] $SystemState, [int] $Limit, [int] $Timeout)
        $ErrorActionPreference = 'Stop'
        $edition = [string] $PSVersionTable.PSEdition
        $version = $PSVersionTable.PSVersion.ToString()
        $result = 'Collected'; $snapshot = $null
        if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT -or
            -not (($edition -eq 'Desktop' -and $PSVersionTable.PSVersion -ge [version]'5.1') -or
                ($edition -eq 'Core' -and $PSVersionTable.PSVersion -ge [version]'7.4'))) {
            $result = 'UnsupportedTarget'
        } elseif ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {
            $result = 'RestrictedEndpoint'
        } else {
            Set-StrictMode -Version Latest
            # Trusted repository source is evaluated in this child scope only.
            . ([scriptblock]::Create($Core))
            . ([scriptblock]::Create($State))
            $snapshot = Get-UpdateAuditTargetInventory -TargetCimSession $null -IncludePackages $Packages `
                -IncludeHistory $History -IncludeSystemState $SystemState -HistoryLimit $Limit -OperationTimeoutSec $Timeout
        }
        [pscustomobject]@{
            ProtocolVersion = 1; Result = $result; TargetPowerShellVersion = $version
            TargetPSEdition = $edition; Snapshot = $snapshot
        } | ConvertTo-Json -Depth 20 -Compress
    } $CoreSource $StateSource $Packages $History $SystemState $Limit $Timeout
}

function Get-UpdateAuditExpectedRemoteSources {
    param([bool] $IncludePackages,[bool] $IncludeHistory,[bool] $IncludeSystemState)
    $expected = [ordered]@{
        OperatingSystem = $true; QFE = $true; DISM = $IncludePackages; WUAHistory = $IncludeHistory
    }
    if ($IncludeSystemState) { $expected['SystemState'] = $true }
    return $expected
}

function New-UpdateAuditRemoteFailure {
    param([string] $RequestedComputerName,[string] $Reason,[object] $Expected,
        [string] $CollectorStartedUtc,[string] $CollectorCompletedUtc,
        [string] $TargetPowerShellVersion = '',[string] $TargetPSEdition = '')
    $sources = @(foreach ($key in $Expected.Keys) {
        if ($Expected[$key]) { New-UpdateAuditSource -Name $key -Status Error -Reason $Reason }
        else { New-UpdateAuditSource -Name $key -Status NotRequested }
    })
    [pscustomobject][ordered]@{
        SchemaVersion=1; ComputerName=$null; RequestedComputerName=$RequestedComputerName
        StartedUtc=$null; CompletedUtc=$null; Sources=$sources; ComplianceStatus='NotAssessed'
        CollectionTransport='PSSession'; CollectionStatus='Error'; CollectionReason=$Reason
        TargetPowerShellVersion=$TargetPowerShellVersion; TargetPSEdition=$TargetPSEdition
        CollectorStartedUtc=$CollectorStartedUtc; CollectorCompletedUtc=$CollectorCompletedUtc
    }
}

function ConvertFrom-UpdateAuditRemoteEnvelope {
    param([AllowEmptyCollection()][object[]] $Payload,[object] $Expected,[string] $RequestedComputerName,
        [string] $CollectorStartedUtc,[string] $CollectorCompletedUtc)
    $failureArgs = @{
        Expected=$Expected; RequestedComputerName=$RequestedComputerName
        CollectorStartedUtc=$CollectorStartedUtc; CollectorCompletedUtc=$CollectorCompletedUtc
    }
    try {
        # Exactly one JSON envelope. Do not silently drop unexpected success output.
        if ($Payload.Count -ne 1 -or $Payload[0] -isnot [string]) { throw 'Malformed remote result.' }
        $jsonArgs = @{ InputObject=$Payload[0]; Depth=30; ErrorAction='Stop' }
        if ((Get-Command ConvertFrom-Json).Parameters.ContainsKey('DateKind')) { $jsonArgs.DateKind='String' }
        $envelope = ConvertFrom-Json @jsonArgs
        if (($envelope.ProtocolVersion -isnot [int] -and $envelope.ProtocolVersion -isnot [long]) -or $envelope.ProtocolVersion -ne 1) { throw 'Unsupported protocol.' }
        if ($envelope.TargetPowerShellVersion -isnot [string] -or $envelope.TargetPSEdition -isnot [string]) { throw 'Malformed target version.' }
        $failureArgs.TargetPowerShellVersion = $envelope.TargetPowerShellVersion
        $failureArgs.TargetPSEdition = $envelope.TargetPSEdition
        if ($envelope.Result -in 'UnsupportedTarget','RestrictedEndpoint') {
            return New-UpdateAuditRemoteFailure @failureArgs -Reason $envelope.Result
        }
        if ($envelope.Result -cne 'Collected') { throw 'Unknown remote result.' }
        $snapshot = $envelope.Snapshot
        if ($null -eq $snapshot -or ($snapshot.SchemaVersion -isnot [int] -and $snapshot.SchemaVersion -isnot [long]) -or $snapshot.SchemaVersion -ne 1 -or
            $snapshot.ComputerName -isnot [string] -or [string]::IsNullOrWhiteSpace($snapshot.ComputerName) -or
            $snapshot.ComplianceStatus -cne 'NotAssessed' -or
            $null -eq $snapshot.StartedUtc -or $null -eq $snapshot.CompletedUtc -or
            @($snapshot.Sources).Count -ne $Expected.Count) { throw 'Malformed snapshot.' }
        $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        $allObserved = $true; $anyEvidence = $false
        foreach ($source in $snapshot.Sources) {
            $name = $source.Source
            if ($name -isnot [string] -or $Expected.Keys -cnotcontains $name -or -not $seen.Add($name)) { throw 'Unexpected source.' }
            if ($source.Status -cnotin 'Observed','Partial','Error','NotRequested' -or $source.Reason -isnot [string]) { throw 'Invalid source status.' }
            if ($source.Records -isnot [array]) { throw 'Malformed record collection.' }
            if ($Expected[$name]) {
                if ($source.Status -ceq 'NotRequested') { throw 'Requested source omitted.' }
                if ($source.Status -cne 'Observed') { $allObserved = $false }
                if ($source.Status -cin 'Observed','Partial') {
                    $anyEvidence = $true
                    if (($source.RecordCount -isnot [int] -and $source.RecordCount -isnot [long]) -or
                        $source.RecordCount -ne $source.Records.Count -or $source.Records -contains $null) { throw 'Record count mismatch.' }
                } elseif ($null -ne $source.RecordCount -or $source.Records.Count -ne 0) { throw 'Invalid failure record count.' }
            } elseif ($source.Status -cne 'NotRequested' -or $null -ne $source.RecordCount -or $source.Records.Count -ne 0) {
                throw 'Unrequested source unexpectedly executed.'
            }
        }
        $status = if ($allObserved) { 'Observed' } elseif ($anyEvidence) { 'Partial' } else { 'Error' }
        $reason = if ($allObserved) { '' } elseif ($anyEvidence) { 'IncompleteSources' } else { 'NoObservedSources' }
        # Reconstruct the outer object; the remote endpoint never supplies collector metadata.
        [pscustomobject][ordered]@{
            SchemaVersion=1; ComputerName=$snapshot.ComputerName; RequestedComputerName=$RequestedComputerName
            StartedUtc=$snapshot.StartedUtc; CompletedUtc=$snapshot.CompletedUtc; Sources=@($snapshot.Sources)
            ComplianceStatus='NotAssessed'; CollectionTransport='PSSession'; CollectionStatus=$status; CollectionReason=$reason
            TargetPowerShellVersion=$envelope.TargetPowerShellVersion; TargetPSEdition=$envelope.TargetPSEdition
            CollectorStartedUtc=$CollectorStartedUtc; CollectorCompletedUtc=$CollectorCompletedUtc
        }
    } catch { New-UpdateAuditRemoteFailure @failureArgs -Reason InvalidRemoteResult }
}

function Invoke-UpdateAuditRemoteSession {
    param([System.Management.Automation.Runspaces.PSSession] $Session,[bool] $IncludePackages,
        [bool] $IncludeHistory,[bool] $IncludeSystemState,[int] $HistoryLimit,[int] $OperationTimeoutSec)
    $started = [datetimeoffset]::UtcNow.ToString('o')
    $expected = Get-UpdateAuditExpectedRemoteSources -IncludePackages $IncludePackages -IncludeHistory $IncludeHistory -IncludeSystemState $IncludeSystemState
    $requested = $Session.ComputerName
    $failureArgs = @{ RequestedComputerName=$requested; Expected=$expected; CollectorStartedUtc=$started }
    if ($Session.State -ne 'Opened' -or $Session.Availability -ne 'Available') {
        return New-UpdateAuditRemoteFailure @failureArgs -CollectorCompletedUtc ([datetimeoffset]::UtcNow.ToString('o')) -Reason SessionUnavailable
    }
    try {
        # Only these two fixed, locally trusted repository files are transmitted.
        $core = [IO.File]::ReadAllText((Join-Path $script:UpdateAuditWorkerRoot 'InventoryCore.ps1'))
        $state = [IO.File]::ReadAllText((Join-Path $script:UpdateAuditWorkerRoot 'SystemState.ps1'))
        $arguments = @($core,$state,$IncludePackages,$IncludeHistory,$IncludeSystemState,$HistoryLimit,$OperationTimeoutSec)
        $payload = @(Invoke-Command -Session $Session -ScriptBlock $script:UpdateAuditRemoteWorker -ArgumentList $arguments -ErrorAction Stop)
        ConvertFrom-UpdateAuditRemoteEnvelope -Payload $payload -Expected $expected -RequestedComputerName $requested `
            -CollectorStartedUtc $started -CollectorCompletedUtc ([datetimeoffset]::UtcNow.ToString('o'))
    } catch {
        $reason = if ($_.CategoryInfo.Category -eq 'PermissionDenied') { 'AccessDenied' } else { 'RemoteInvocationFailed' }
        New-UpdateAuditRemoteFailure @failureArgs -CollectorCompletedUtc ([datetimeoffset]::UtcNow.ToString('o')) -Reason $reason
    }
}
