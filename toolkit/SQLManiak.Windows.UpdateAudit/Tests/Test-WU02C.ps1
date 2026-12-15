# No live sessions/jobs; deterministic scheduler tests through private seams.
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-WU02B.ps1')
$module=Import-Module (Join-Path $PSScriptRoot '../SQLManiak.Windows.UpdateAudit.psd1') -Force -PassThru
function Assert-True([bool]$Condition,[string]$Label) { if (-not $Condition) { throw "FAILED: $Label" } }
$fixtures=& $module {
    $expected=Get-UpdateAuditExpectedRemoteSources -IncludePackages $false -IncludeHistory $false -IncludeSystemState $false
    function New-SyntheticEnvelope([string]$Name) {
        $now='2026-02-02T12:00:00Z'
        $snapshot=[pscustomobject]@{
            SchemaVersion=1;ComputerName=$Name;StartedUtc=$now;CompletedUtc=$now;ComplianceStatus='NotAssessed'
            Sources=@(
                New-UpdateAuditSource -Name OperatingSystem -Status Observed -Records @([pscustomobject]@{BuildNumber='20348'})
                New-UpdateAuditSource -Name QFE -Status Observed -Records @()
                New-UpdateAuditSource -Name DISM -Status NotRequested
                New-UpdateAuditSource -Name WUAHistory -Status NotRequested
            )
        }
        [pscustomobject]@{ProtocolVersion=1;Result='Collected';TargetPowerShellVersion='5.1';TargetPSEdition='Desktop';Snapshot=$snapshot} | ConvertTo-Json -Depth 20 -Compress
    }
    $simulation=[pscustomobject]@{Tick=0L;Active=0;MaxActive=0;Starts=[System.Collections.Generic.List[string]]::new();Stops=[System.Collections.Generic.List[string]]::new();Cleanups=[System.Collections.Generic.List[string]]::new();CancelFails=$false}
    $targets=@(
        New-UpdateAuditBatchTarget -Name 'slow' -Session $null
        New-UpdateAuditBatchTarget -Name 'fast' -Session $null
        New-UpdateAuditBatchTarget -Name 'connection-error' -Session $null -FailureReason ConnectionFailed
        New-UpdateAuditBatchTarget -Name 'timeout' -Session $null
        New-UpdateAuditBatchTarget -Name 'start-error' -Session $null
        New-UpdateAuditBatchTarget -Name 'receive-error' -Session $null
        New-UpdateAuditBatchTarget -Name 'job-failed' -Session $null
    )
    $startMock={ param($target)
        $simulation.Starts.Add($target.Name)
        if ($target.Name -eq 'start-error') { throw 'sensitive mock detail' }
        $simulation.Active++; $simulation.MaxActive=[Math]::Max($simulation.MaxActive,$simulation.Active)
        [pscustomobject]@{Name=$target.Name;StartTick=$simulation.Tick}
    }
    $stateMock={ param($job)
        $age=$simulation.Tick-$job.StartTick
        if ($job.Name -eq 'timeout') { return 'Running' }
        if ($job.Name -eq 'job-failed') { return 'Failed' }
        $duration=if ($job.Name -eq 'slow') { 600 } else { 100 }
        if ($age -ge $duration) { 'Completed' } else { 'Running' }
    }
    $receiveMock={ param($job) if ($job.Name -eq 'receive-error') { throw 'test receive failure' }; New-SyntheticEnvelope $job.Name }
    $cancelMock={ param($job) $simulation.Stops.Add($job.Name); if ($simulation.CancelFails) { throw 'stop failed' } }
    $cleanupMock={ param($job) $simulation.Cleanups.Add($job.Name); $simulation.Active-- }
    $argsBatch=@{Expected=$expected;ThrottleLimit=2;TargetTimeoutSec=1;BatchId='synthetic';Start=$startMock;State=$stateMock;Receive=$receiveMock;Cancel=$cancelMock;Cleanup=$cleanupMock;Clock={$simulation.Tick};Pause={$simulation.Tick+=100}}
    $results=@(Invoke-UpdateAuditBatchScheduler @argsBatch -Targets $targets)
    $max=$simulation.MaxActive; $activeAfter=$simulation.Active; $starts=$simulation.Starts.ToArray();$stops=$simulation.Stops.ToArray();$cleanups=$simulation.Cleanups.ToArray()
    $simulation.Tick=0;$simulation.Active=0;$simulation.MaxActive=0;$simulation.Starts.Clear();$simulation.Stops.Clear();$simulation.Cleanups.Clear();$simulation.CancelFails=$true
    $argsBatch.ThrottleLimit=1
    $abortTargets=@((New-UpdateAuditBatchTarget -Name 'timeout' -Session $null),(New-UpdateAuditBatchTarget -Name 'never-start' -Session $null))
    $aborted=@(Invoke-UpdateAuditBatchScheduler @argsBatch -Targets $abortTargets)
    [pscustomobject]@{Results=$results;MaxActive=$max;ActiveAfter=$activeAfter;Starts=$starts;Stops=$stops;Cleanups=$cleanups;Aborted=$aborted;AbortStarts=$simulation.Starts.ToArray()}
}
$rows=$fixtures.Results
Assert-True ($rows.Count -eq 7) 'one result per input target'
Assert-True ($fixtures.MaxActive -eq 2 -and $fixtures.ActiveAfter -eq 0) 'throttle and cleanup'
Assert-True (($rows.RequestedComputerName -join ',') -eq 'slow,fast,connection-error,timeout,start-error,receive-error,job-failed') 'input order'
Assert-True ($rows[0].CollectionStatus -eq 'Observed' -and $rows[1].CollectionStatus -eq 'Observed') 'successful targets'
Assert-True ($rows[0].CollectionDurationMilliseconds -eq 600 -and $rows[1].CollectionDurationMilliseconds -eq 100) 'monotonic duration'
Assert-True ($rows[2].CollectionReason -eq 'ConnectionFailed' -and $null -eq $rows[2].CollectionDurationMilliseconds) 'connection failure no job'
Assert-True ($fixtures.Starts -notcontains 'connection-error') 'failed connection never scheduled'
Assert-True ($rows[3].CollectionReason -eq 'TargetTimeout' -and $rows[3].CancellationStatus -eq 'Requested' -and $rows[3].CollectionDurationMilliseconds -ge 1000) 'deadline and stop request'
Assert-True ($rows[4].CollectionReason -eq 'JobStartFailed' -and $rows[5].CollectionReason -eq 'JobReceiveFailed' -and $rows[6].CollectionReason -eq 'RemoteJobFailed') 'independent error statuses'
Assert-True ($fixtures.Stops.Count -eq 1 -and $fixtures.Stops[0] -eq 'timeout' -and $fixtures.Cleanups.Count -eq 5) 'only owned jobs stopped and cleaned'
Assert-True ($fixtures.Aborted[0].CancellationStatus -eq 'Failed' -and $fixtures.Aborted[1].CollectionReason -eq 'BatchSchedulingAborted' -and $fixtures.AbortStarts -notcontains 'never-start') 'fail closed after cancellation failure'
Assert-True ($rows[3].Sources[2].Status -eq 'NotRequested' -and $rows[3].Sources[0].Status -eq 'Error') 'timeout preserves requested scopes'
$temp=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($temp)
try {
    $json=Join-Path $temp 'batch.json';$csv=Join-Path $temp 'batch.csv'
    $rows | Export-SqlManiakWindowsUpdateReport -Format JSON -Path $json | Out-Null
    $rows | Export-SqlManiakWindowsUpdateReport -Format CSV -Path $csv | Out-Null
    $parsed=@(Get-Content -LiteralPath $json -Raw | ConvertFrom-Json)
    Assert-True ($parsed.Count -eq 7 -and $parsed[3].BatchOrdinal -eq 4 -and $parsed[3].CollectionReason -eq 'TargetTimeout') 'JSON batch evidence'
    $csvRows=@(Import-Csv -LiteralPath $csv)
    Assert-True (@($csvRows | Where-Object { $_.RequestedComputerName -eq 'timeout' -and $_.CollectionReason -eq 'TargetTimeout' -and $_.CancellationStatus -eq 'Requested' }).Count -eq 4) 'CSV timed-out source summaries'
} finally { Remove-Item -LiteralPath $temp -Recurse -Force }
'WU-02C: PASS (WU-02B regression, bounded scheduler, input order, durations, isolated failures, timeout/cancel, fail-closed, JSON/CSV)'
