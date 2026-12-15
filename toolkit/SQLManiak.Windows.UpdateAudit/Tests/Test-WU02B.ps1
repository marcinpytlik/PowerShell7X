# No live calls, no sessions created; synthetic worker protocol and projection.
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'Test-WU02A.ps1')
$module = Import-Module (Join-Path $PSScriptRoot '../SQLManiak.Windows.UpdateAudit.psd1') -Force -PassThru
function Assert-True([bool] $Condition,[string] $Label) { if (-not $Condition) { throw "FAILED: $Label" } }
$fixtures = & $module {
    $expected = Get-UpdateAuditExpectedRemoteSources -IncludePackages $true -IncludeHistory $false -IncludeSystemState $true
    $start='2026-02-02T12:00:00Z'; $end='2026-02-02T12:01:00Z'
    $argsRemote=@{Expected=$expected;RequestedComputerName='target.example.test';CollectorStartedUtc=$start;CollectorCompletedUtc=$end}
    $snapshot=[pscustomobject]@{
        SchemaVersion=1;ComputerName='TARGET';StartedUtc=$start;CompletedUtc=$end;ComplianceStatus='NotAssessed'
        Sources=@(
            New-UpdateAuditSource -Name OperatingSystem -Status Observed -Records @([pscustomobject]@{BuildNumber='20348'})
            New-UpdateAuditSource -Name QFE -Status Observed -Records @([pscustomobject]@{Id='KB5000001';Description='synthetic';State='ReportedByQFE';KB=@('KB5000001')})
            New-UpdateAuditSource -Name DISM -Status Error -Reason ReadFailed
            New-UpdateAuditSource -Name WUAHistory -Status NotRequested
            New-UpdateAuditSource -Name SystemState -Status Observed -Records @([pscustomobject]@{FullBuild='20348.123';RebootAssessment='NoSelectedSignalObserved'})
        )
    }
    $envelope=[pscustomobject]@{ProtocolVersion=1;Result='Collected';TargetPowerShellVersion='5.1.20348.1';TargetPSEdition='Desktop';Snapshot=$snapshot}
    $json=ConvertTo-Json -InputObject $envelope -Depth 20 -Compress
    $partial=ConvertFrom-UpdateAuditRemoteEnvelope @argsRemote -Payload @($json)
    $snapshot.Sources[2]=New-UpdateAuditSource -Name DISM -Status Observed -Records @()
    $complete=ConvertFrom-UpdateAuditRemoteEnvelope @argsRemote -Payload @((ConvertTo-Json $envelope -Depth 20 -Compress))
    $snapshot.Sources[2].RecordCount=5
    $countMismatch=ConvertFrom-UpdateAuditRemoteEnvelope @argsRemote -Payload @((ConvertTo-Json $envelope -Depth 20 -Compress))
    $snapshot.Sources[2]=New-UpdateAuditSource -Name DISM -Status NotRequested
    $omitted=ConvertFrom-UpdateAuditRemoteEnvelope @argsRemote -Payload @((ConvertTo-Json $envelope -Depth 20 -Compress))
    $snapshot.Sources[2]=New-UpdateAuditSource -Name QFE -Status Observed -Records @()
    $duplicate=ConvertFrom-UpdateAuditRemoteEnvelope @argsRemote -Payload @((ConvertTo-Json $envelope -Depth 20 -Compress))
    $snapshot.Sources[2]=New-UpdateAuditSource -Name DISM -Status Error -Reason ReadFailed
    $snapshot.Sources[3]=New-UpdateAuditSource -Name WUAHistory -Status Observed -Records @()
    $unrequested=ConvertFrom-UpdateAuditRemoteEnvelope @argsRemote -Payload @((ConvertTo-Json $envelope -Depth 20 -Compress))
    $bad=ConvertFrom-UpdateAuditRemoteEnvelope @argsRemote -Payload @('not-json')
    $multiple=ConvertFrom-UpdateAuditRemoteEnvelope @argsRemote -Payload @($json,'noise')
    $envelope.Result='RestrictedEndpoint';$envelope.Snapshot=$null
    $restricted=ConvertFrom-UpdateAuditRemoteEnvelope @argsRemote -Payload @((ConvertTo-Json $envelope -Depth 20 -Compress))
    $failure=New-UpdateAuditRemoteFailure @argsRemote -Reason SessionUnavailable
    # Execute only a synthetic worker in a child scope, no real provider code.
    $fakeCore = @'
function Get-UpdateAuditTargetInventory {
    param($TargetCimSession,$IncludePackages,$IncludeHistory,$IncludeSystemState,$HistoryLimit,$OperationTimeoutSec)
    [pscustomobject]@{Synthetic=$true;Packages=$IncludePackages;History=$IncludeHistory;SystemState=$IncludeSystemState;Limit=$HistoryLimit;Timeout=$OperationTimeoutSec}
}
'@
    $workerPayload=@(& $script:UpdateAuditRemoteWorker $fakeCore '# synthetic no-op' $true $false $true 25 12)
    $worker=ConvertFrom-Json -InputObject $workerPayload[0] -ErrorAction Stop
    [pscustomobject]@{Partial=$partial;Complete=$complete;CountMismatch=$countMismatch;Omitted=$omitted;Duplicate=$duplicate;Unrequested=$unrequested;Bad=$bad;Multiple=$multiple;Restricted=$restricted;Failure=$failure;Worker=$worker;WorkerCount=$workerPayload.Count}
}
Assert-True ($fixtures.Partial.CollectionStatus -eq 'Partial') 'partial source retained'
Assert-True ($fixtures.Partial.RequestedComputerName -eq 'target.example.test' -and $fixtures.Partial.ComputerName -eq 'TARGET') 'requested and observed identities distinct'
Assert-True ($fixtures.Partial.TargetPSEdition -eq 'Desktop' -and $fixtures.Partial.TargetPowerShellVersion -eq '5.1.20348.1') 'target engine metadata'
Assert-True ($fixtures.Partial.Sources[1].Records[0].KB[0] -eq 'KB5000001') 'nested record survives JSON'
Assert-True ($fixtures.Complete.CollectionStatus -eq 'Observed') 'all requested observed'
foreach ($bad in @($fixtures.CountMismatch,$fixtures.Omitted,$fixtures.Duplicate,$fixtures.Unrequested,$fixtures.Bad,$fixtures.Multiple)) {
    Assert-True ($bad.CollectionStatus -eq 'Error' -and $bad.CollectionReason -eq 'InvalidRemoteResult') 'malformed result rejected'
}
Assert-True ($fixtures.Restricted.CollectionReason -eq 'RestrictedEndpoint') 'restricted endpoint explicit'
Assert-True ($null -eq $fixtures.Failure.ComputerName -and $fixtures.Failure.RequestedComputerName -eq 'target.example.test') 'no fabricated observed identity'
Assert-True ($fixtures.Failure.Sources[3].Status -eq 'NotRequested' -and $fixtures.Failure.Sources[2].Status -eq 'Error') 'requested error vs not requested'
Assert-True ($fixtures.WorkerCount -eq 1 -and $fixtures.Worker.Result -eq 'Collected' -and $fixtures.Worker.Snapshot.Synthetic -eq $true) 'synthetic worker JSON envelope'
Assert-True ($fixtures.Worker.Snapshot.Packages -eq $true -and $fixtures.Worker.Snapshot.History -eq $false -and $fixtures.Worker.Snapshot.Limit -eq 25) 'worker options'
$temp=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N')); [void][IO.Directory]::CreateDirectory($temp)
try {
    $path=Join-Path $temp 'remote.csv'
    @($fixtures.Partial,$fixtures.Failure) | Export-SqlManiakWindowsUpdateReport -Format CSV -Path $path | Out-Null
    $rows=@(Import-Csv -LiteralPath $path)
    Assert-True (@($rows | Where-Object { $_.CollectionReason -eq 'SessionUnavailable' -and $_.RequestedComputerName -eq 'target.example.test' -and $_.Source -eq 'DISM' -and $_.Status -eq 'Error' }).Count -eq 1) 'failed host CSV evidence'
    Assert-True (@($rows | Where-Object { $_.Id -eq 'KB5000001' -and $_.CollectionTransport -eq 'PSSession' }).Count -eq 1) 'successful nested CSV evidence'
} finally { Remove-Item -LiteralPath $temp -Recurse -Force }
'WU-02B: PASS (WU-02A regression, synthetic worker, remote protocol, source isolation, malformed envelopes, CSV)'
