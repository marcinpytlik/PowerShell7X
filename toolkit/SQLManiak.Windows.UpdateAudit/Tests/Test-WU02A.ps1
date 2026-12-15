# Synthetic tests only. No CIM, registry reads, WUA, network, or reboot.
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'Test-WU01.ps1')
$module = Import-Module (Join-Path $PSScriptRoot '../SQLManiak.Windows.UpdateAudit.psd1') -Force -PassThru
function Assert-True([bool] $Condition, [string] $Label) {
    if (-not $Condition) { throw "FAILED: $Label" }
}
$fixtures = & $module {
    $when = [datetimeoffset]'2026-02-02T12:00:00Z'
    $boot = [datetimeoffset]'2026-02-01T10:00:00Z'
    $os = [pscustomobject]@{ BuildNumber='20348'; LastBootUpTime=$boot }
    $registry = [pscustomobject]@{ Status='Observed'; Build='20348'; UBR=0 }
    $signals = [pscustomobject]@{
        CBSRebootPending='NotObserved';WindowsUpdateRebootRequired='NotObserved'
        PendingFileRenameOperations='NotObserved';PendingFileRenameOperations2='NotObserved';WuaRebootRequired='NotObserved'
    }
    $argsState = @{ OsRecord=$os;RegistryBuild=$registry;Signals=$signals;ObservedUtc=$when;LocalTimeZone=[TimeZoneInfo]::Utc }
    $clear = ConvertTo-UpdateAuditSystemState @argsState
    $signals.CBSRebootPending='Observed'; $signals.WuaRebootRequired='Unknown'
    $positive = ConvertTo-UpdateAuditSystemState @argsState
    $signals.CBSRebootPending='NotObserved'
    $unknown = ConvertTo-UpdateAuditSystemState @argsState
    $registry.Build='26100'
    $conflict = ConvertTo-UpdateAuditSystemState @argsState
    $registry.Build='20348';$registry.UBR=-1
    $badUbr = ConvertTo-UpdateAuditSystemState @argsState
    $registry.UBR=1234
    $os.LastBootUpTime=[datetimeoffset]'2026-02-03T00:00:00Z'
    $future = ConvertTo-UpdateAuditSystemState @argsState
    $os.LastBootUpTime=[datetime]::SpecifyKind([datetime]'2026-02-01T10:00:00', [DateTimeKind]::Unspecified)
    $local = ConvertTo-UpdateAuditSystemState @argsState
    $os.LastBootUpTime='01/02/2026'
    $raw = ConvertTo-UpdateAuditSystemState @argsState
    $missing = ConvertTo-UpdateAuditSystemState -OsRecord $null -RegistryBuild $null -Signals $null -ObservedUtc $when -LocalTimeZone ([TimeZoneInfo]::Utc)
    [pscustomobject]@{
        Clear=$clear;Positive=$positive;Unknown=$unknown;Conflict=$conflict;BadUbr=$badUbr;Future=$future;Local=$local;Raw=$raw;Missing=$missing
        RenameAbsent=ConvertTo-UpdateAuditRenameSignal -Value $null -Present $false -IsMultiString $false
        RenameMalformed=ConvertTo-UpdateAuditRenameSignal -Value 'not multistring' -Present $true -IsMultiString $false
        RenameEmpty=ConvertTo-UpdateAuditRenameSignal -Value ([string[]]@()) -Present $true -IsMultiString $true
        RenamePresent=ConvertTo-UpdateAuditRenameSignal -Value ([string[]]@('synthetic-path','')) -Present $true -IsMultiString $true
    }
}
Assert-True ($fixtures.Clear.Status -eq 'Observed') 'all checks observed'
Assert-True ($fixtures.Clear.Records[0].FullBuild -eq '20348.0') 'zero UBR valid'
Assert-True ($fixtures.Clear.Records[0].UptimeSeconds -eq 93600) 'uptime UTC'
Assert-True ($fixtures.Clear.Records[0].RebootAssessment -eq 'NoSelectedSignalObserved') 'no selected signal is not compliance'
Assert-True ($fixtures.Positive.Status -eq 'Partial' -and $fixtures.Positive.Records[0].RebootAssessment -eq 'SignalObserved') 'positive prevails over unknown'
Assert-True ($fixtures.Unknown.Records[0].RebootAssessment -eq 'Unknown') 'unknown not false'
Assert-True ($fixtures.Conflict.Records[0].BuildStatus -eq 'Conflict' -and $null -eq $fixtures.Conflict.Records[0].FullBuild) 'conflict not combined'
Assert-True ($fixtures.BadUbr.Records[0].BuildStatus -eq 'Unknown' -and $null -eq $fixtures.BadUbr.Records[0].FullBuild) 'malformed UBR'
Assert-True ($fixtures.Future.Records[0].BootStatus -eq 'Unknown' -and $null -eq $fixtures.Future.Records[0].UptimeSeconds) 'future boot no negative uptime'
Assert-True ($fixtures.Local.Records[0].UptimeSeconds -eq 93600) 'local typed wallclock with known timezone'
Assert-True ($fixtures.Raw.Records[0].BootStatus -eq 'Unknown') 'raw date not guessed'
Assert-True ($fixtures.Missing.Status -eq 'Partial' -and $fixtures.Missing.Records[0].RebootAssessment -eq 'Unknown') 'missing input retained'
Assert-True ($fixtures.RenameAbsent -eq 'NotObserved' -and $fixtures.RenameMalformed -eq 'Unknown') 'registry value distinction'
Assert-True ($fixtures.RenameEmpty -eq 'NotObserved' -and $fixtures.RenamePresent -eq 'Observed') 'rename signals no paths exported'
$fixture = [pscustomobject]@{SchemaVersion=1;ComputerName='synthetic';StartedUtc='2026-02-02T12:00:00Z';CompletedUtc='2026-02-02T12:01:00Z';ComplianceStatus='NotAssessed';Sources=@($fixtures.Clear)}
$temp = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($temp)
try {
    $json = Join-Path $temp 'state.json'; $csv = Join-Path $temp 'state.csv'
    $fixture | Export-SqlManiakWindowsUpdateReport -Format JSON -Path $json | Out-Null
    $fixture | Export-SqlManiakWindowsUpdateReport -Format CSV -Path $csv | Out-Null
    $decoded = @(Get-Content -LiteralPath $json -Raw | ConvertFrom-Json)
    Assert-True ($decoded[0].Sources[0].Records[0].FullBuild -eq '20348.0') 'JSON system state'
    $rows = @(Import-Csv -LiteralPath $csv)
    $record = @($rows | Where-Object RowType -eq Record)
    Assert-True ($rows.Count -eq 2 -and $record[0].FullBuild -eq '20348.0' -and $record[0].UptimeSeconds -eq '93600') 'CSV system state'
    Assert-True ($record[0].RebootAssessment -eq 'NoSelectedSignalObserved') 'CSV reboot assessment'
} finally { Remove-Item -LiteralPath $temp -Recurse -Force }
'WU-02A: PASS (WU-01 regression, build/UBR, uptime, reboot signals, uncertainty, JSON/CSV)'
