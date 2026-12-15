function New-UpdateAuditBatchTarget {
    param([string] $Name,[object] $Session,[string] $FailureReason='',
        [string] $ConnectionStartedUtc='',[string] $ConnectionCompletedUtc='')
    [pscustomobject]@{ Name=$Name; Session=$Session; FailureReason=$FailureReason
        ConnectionStartedUtc=$ConnectionStartedUtc; ConnectionCompletedUtc=$ConnectionCompletedUtc }
}

function Add-UpdateAuditBatchMetadata {
    param([object] $Snapshot,[object] $Target,[int] $Ordinal,[string] $BatchId,
        [int] $TargetTimeoutSec,[AllowNull()][object] $DurationMilliseconds,
        [string] $CancellationStatus,[string] $JobCleanupStatus)
    $extras = [ordered]@{
        BatchId=$BatchId; BatchOrdinal=$Ordinal; TargetTimeoutSec=$TargetTimeoutSec
        CollectionDurationMilliseconds=$DurationMilliseconds
        ConnectionStartedUtc=$Target.ConnectionStartedUtc; ConnectionCompletedUtc=$Target.ConnectionCompletedUtc
        CancellationStatus=$CancellationStatus; JobCleanupStatus=$JobCleanupStatus
    }
    foreach ($key in $extras.Keys) { $Snapshot | Add-Member -NotePropertyName $key -NotePropertyValue $extras[$key] -Force }
    return $Snapshot
}

function Invoke-UpdateAuditBatchScheduler {
    # Private injection seams: synthetic tests exercise the real scheduler without jobs/network.
    param([object[]] $Targets,[object] $Expected,[int] $ThrottleLimit,[int] $TargetTimeoutSec,[string] $BatchId,
        [scriptblock] $Start,[scriptblock] $State,[scriptblock] $Receive,[scriptblock] $Cancel,[scriptblock] $Cleanup,
        [scriptblock] $Clock,[scriptblock] $Pause)
    $active=[System.Collections.Generic.List[object]]::new()
    $results=[object[]]::new($Targets.Count)
    $next=0; $abortScheduling=$false
    try {
        while ($next -lt $Targets.Count -or $active.Count -gt 0) {
            # Fill open slots, never issue more jobs than ThrottleLimit.
            while ($next -lt $Targets.Count -and $active.Count -lt $ThrottleLimit) {
                $index=$next; $next++
                $target=$Targets[$index]
                $started=[datetimeoffset]::UtcNow.ToString('o')
                $tick=[long](& $Clock)
                $failureArgs=@{ RequestedComputerName=$target.Name; Expected=$Expected;CollectorStartedUtc=$started }
                if ($abortScheduling -or -not [string]::IsNullOrWhiteSpace($target.FailureReason)) {
                    $reason=if (-not [string]::IsNullOrWhiteSpace($target.FailureReason)) { $target.FailureReason } else { 'BatchSchedulingAborted' }
                    $failure=New-UpdateAuditRemoteFailure @failureArgs -CollectorCompletedUtc ([datetimeoffset]::UtcNow.ToString('o')) -Reason $reason
                    $results[$index]=Add-UpdateAuditBatchMetadata -Snapshot $failure -Target $target -Ordinal ($index+1) -BatchId $BatchId -TargetTimeoutSec $TargetTimeoutSec -DurationMilliseconds $null -CancellationStatus NotRequested -JobCleanupStatus NotApplicable
                    continue
                }
                try {
                    $job=& $Start $target
                    if ($null -eq $job) { throw 'No job returned.' }
                    $active.Add([pscustomobject]@{Index=$index;Target=$target;Job=$job;StartedUtc=$started;StartedTick=$tick})
                } catch {
                    $reason=if ($_.CategoryInfo.Category -eq 'PermissionDenied') { 'AccessDenied' } else { 'JobStartFailed' }
                    $failure=New-UpdateAuditRemoteFailure @failureArgs -CollectorCompletedUtc ([datetimeoffset]::UtcNow.ToString('o')) -Reason $reason
                    $results[$index]=Add-UpdateAuditBatchMetadata -Snapshot $failure -Target $target -Ordinal ($index+1) -BatchId $BatchId -TargetTimeoutSec $TargetTimeoutSec -DurationMilliseconds ([Math]::Max([long]0,([long](& $Clock)-$tick))) -CancellationStatus NotRequested -JobCleanupStatus NotApplicable
                }
            }
            # Snapshot of active list; remove completed slots as we process them.
            foreach ($item in $active.ToArray()) {
                $elapsed=[Math]::Max([long]0,([long](& $Clock)-$item.StartedTick))
                $status='StateReadFailed'
                try { $status=[string](& $State $item.Job) } catch { $status='StateReadFailed' }
                $terminal=$status -in 'Completed','Failed','Stopped','Disconnected','StateReadFailed'
                $timedOut=-not $terminal -and $elapsed -ge ([long]$TargetTimeoutSec*1000)
                if (-not $terminal -and -not $timedOut) { continue }
                $complete=[datetimeoffset]::UtcNow.ToString('o')
                $failureArgs=@{RequestedComputerName=$item.Target.Name;Expected=$Expected;CollectorStartedUtc=$item.StartedUtc;CollectorCompletedUtc=$complete}
                $cancelStatus='NotRequested'; $cleanupStatus='Succeeded'; $snapshot=$null
                try {
                    if ($timedOut) {
                        $snapshot=New-UpdateAuditRemoteFailure @failureArgs -Reason TargetTimeout
                        try { & $Cancel $item.Job | Out-Null; $cancelStatus='Requested' } catch { $cancelStatus='Failed' }
                    } elseif ($status -eq 'Completed') {
                        try {
                            $payload=@(& $Receive $item.Job)
                            $snapshot=ConvertFrom-UpdateAuditRemoteEnvelope -Payload $payload @failureArgs
                        } catch { $snapshot=New-UpdateAuditRemoteFailure @failureArgs -Reason JobReceiveFailed }
                    } else {
                        $reason=switch ($status) { 'Failed' {'RemoteJobFailed'} 'Stopped' {'RemoteJobStopped'} 'Disconnected' {'RemoteJobDisconnected'} default {'JobStateReadFailed'} }
                        $snapshot=New-UpdateAuditRemoteFailure @failureArgs -Reason $reason
                        if ($status -in 'Disconnected','StateReadFailed') {
                            try { & $Cancel $item.Job | Out-Null; $cancelStatus='Requested' } catch { $cancelStatus='Failed' }
                        }
                    }
                } finally {
                    try { & $Cleanup $item.Job | Out-Null } catch { $cleanupStatus='Failed' }
                    [void]$active.Remove($item)
                    if ($cleanupStatus -eq 'Failed' -or $cancelStatus -eq 'Failed') { $abortScheduling=$true }
                }
                $results[$item.Index]=Add-UpdateAuditBatchMetadata -Snapshot $snapshot -Target $item.Target -Ordinal ($item.Index+1) -BatchId $BatchId -TargetTimeoutSec $TargetTimeoutSec -DurationMilliseconds $elapsed -CancellationStatus $cancelStatus -JobCleanupStatus $cleanupStatus
            }
            if ($active.Count -gt 0) { & $Pause | Out-Null }
        }
    } finally {
        # Ctrl+C / terminating error: attempt cancellation of only jobs we started.
        # Transport may prevent interruption; no claims about remote termination.
        foreach ($item in $active.ToArray()) {
            try { & $Cancel $item.Job | Out-Null } catch { Write-Warning 'Batch job cancellation failed.' }
            try { & $Cleanup $item.Job | Out-Null } catch { Write-Warning 'Batch job cleanup failed.' }
        }
    }
    # Ordered by input target, not completion order; all normal outcomes retained.
    foreach ($result in $results) { $result }
}

function Get-SqlManiakWindowsUpdateBatch {
    <#
    .SYNOPSIS
    Collects update evidence on an explicit list of approved computers or existing sessions.
    .DESCRIPTION
    Sequential session opening for name mode, then bounded parallel remote jobs; no remote config or module installation. Deadline starts at job submission and cancellation is best effort. Only owned sessions/jobs are removed.
    #>
    [CmdletBinding(DefaultParameterSetName='Names')]
    param(
        [Parameter(Mandatory,ParameterSetName='Names')][ValidateCount(1,64)]
        [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9.-]{0,252}$')][string[]]$ComputerName,
        [Parameter(Mandatory,ParameterSetName='Sessions')][ValidateCount(1,64)]
        [ValidateNotNullOrEmpty()][System.Management.Automation.Runspaces.PSSession[]]$PSSession,
        [Parameter(ParameterSetName='Names')][ValidateRange(1,120)][int]$ConnectionTimeoutSec=30,
        [Parameter(ParameterSetName='Names')][ValidateNotNullOrEmpty()][string]$ConfigurationName,
        [ValidateRange(1,16)][int]$ThrottleLimit=4,
        [ValidateRange(1,3600)][int]$TargetTimeoutSec=180,
        [ValidateRange(1,300)][int]$OperationTimeoutSec=30,
        [switch]$IncludePackages,[switch]$IncludeHistory,[switch]$IncludeSystemState,
        [ValidateRange(1,10000)][int]$HistoryLimit=200
    )
    if (-not $IsWindows) { throw 'Batch inventory requires PowerShell 7.x on Windows.' }
    $owned=[System.Collections.Generic.List[object]]::new()
    $targets=[System.Collections.Generic.List[object]]::new()
    $batchId=[guid]::NewGuid().ToString('D')
    $seen=[System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    # Validate entire input before any session creation / collection.
    if ($PSCmdlet.ParameterSetName -eq 'Names') {
        foreach ($name in $ComputerName) { if (-not $seen.Add($name)) { throw 'Duplicate computer name.' } }
    } else {
        foreach ($session in $PSSession) {
            if ($null -eq $session -or -not $seen.Add($session.InstanceId.ToString())) { throw 'Null or duplicate session.' }
        }
    }
    $expected=Get-UpdateAuditExpectedRemoteSources -IncludePackages ([bool]$IncludePackages) -IncludeHistory ([bool]$IncludeHistory) -IncludeSystemState ([bool]$IncludeSystemState)
    # Read only fixed, trusted local worker files before contacting targets.
    $core=[IO.File]::ReadAllText((Join-Path $script:UpdateAuditWorkerRoot 'InventoryCore.ps1'))
    $state=[IO.File]::ReadAllText((Join-Path $script:UpdateAuditWorkerRoot 'SystemState.ps1'))
    $arguments=@($core,$state,[bool]$IncludePackages,[bool]$IncludeHistory,[bool]$IncludeSystemState,$HistoryLimit,$OperationTimeoutSec)
    try {
        if ($PSCmdlet.ParameterSetName -eq 'Names') {
            # Explicit, sequential connection stage; OpenTimeout is WSMan setting, not wall-clock guarantee.
            $option=New-PSSessionOption -OpenTimeout ($ConnectionTimeoutSec*1000) -ErrorAction Stop
            foreach ($name in $ComputerName) {
                $startUtc=[datetimeoffset]::UtcNow.ToString('o')
                $session=$null; $reason=''
                try {
                    $connect=@{ComputerName=$name;SessionOption=$option;ErrorAction='Stop'}
                    if ($PSBoundParameters.ContainsKey('ConfigurationName')) { $connect.ConfigurationName=$ConfigurationName }
                    $session=New-PSSession @connect
                    $owned.Add($session)
                } catch { $reason='ConnectionFailed' }
                $targets.Add((New-UpdateAuditBatchTarget -Name $name -Session $session -FailureReason $reason -ConnectionStartedUtc $startUtc -ConnectionCompletedUtc ([datetimeoffset]::UtcNow.ToString('o'))))
            }
        } else {
            foreach ($session in $PSSession) { $targets.Add((New-UpdateAuditBatchTarget -Name $session.ComputerName -Session $session)) }
        }
        foreach ($target in $targets) {
            if ($target.FailureReason -eq '' -and ($null -eq $target.Session -or $target.Session.State -ne 'Opened' -or $target.Session.Availability -ne 'Available')) {
                $target.FailureReason='SessionUnavailable'
            }
        }
        $batchStopwatch=[Diagnostics.Stopwatch]::StartNew()
        $startJob={ param($target) Invoke-Command -Session $target.Session -ScriptBlock $script:UpdateAuditRemoteWorker -ArgumentList $arguments -AsJob -ErrorAction Stop }
        $getState={ param($job) [string]$job.State }
        $receive={ param($job) Receive-Job -Job $job -ErrorAction Stop }
        $cancel={ param($job) Stop-Job -Job $job -ErrorAction Stop }
        $cleanup={ param($job) Remove-Job -Job $job -Force -ErrorAction Stop }
        Invoke-UpdateAuditBatchScheduler -Targets $targets.ToArray() -Expected $expected -ThrottleLimit $ThrottleLimit -TargetTimeoutSec $TargetTimeoutSec `
            -BatchId $batchId -Start $startJob -State $getState -Receive $receive -Cancel $cancel -Cleanup $cleanup `
            -Clock { $batchStopwatch.ElapsedMilliseconds } -Pause { Start-Sleep -Milliseconds 100 }
    } finally {
        foreach ($session in $owned) {
            try { Remove-PSSession -Session $session -ErrorAction Stop } catch { Write-Warning 'Owned PSSession cleanup failed.' }
        }
    }
}
