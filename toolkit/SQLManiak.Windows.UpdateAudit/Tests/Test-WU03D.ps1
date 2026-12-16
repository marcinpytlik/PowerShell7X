# Synthetic only. No cluster discovery, remoting or update actions.
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-WU03C.ps1')
$module=Import-Module (Join-Path $PSScriptRoot '../SQLManiak.Windows.UpdateAudit.psd1') -Force -PassThru
function Assert-True([bool]$Condition,[string]$Label) { if (-not $Condition) { throw "FAILED: $Label" } }
function Assert-Throws([scriptblock]$Action,[string]$Label) {
    $caught=$false
    try { & $Action | Out-Null } catch { $caught=$true }
    Assert-True $caught $Label
}
$fixtures=& $module {
    function New-Node([string]$Request,[string]$Name,[int]$Ubr,[string]$Kb,[string]$PackageState,[string]$Reboot) {
        $signals=if ($Reboot -eq 'SignalObserved') {'Observed'} else {'NotObserved'}
        [pscustomobject]@{
            SchemaVersion=1;RequestedComputerName=$Request;ComputerName=$Name;StartedUtc='2026-02-03T10:00:00Z';CompletedUtc='2026-02-03T10:02:00Z';ComplianceStatus='NotAssessed'
            Sources=@(
                New-UpdateAuditSource -Name OperatingSystem -Status Observed -Records @([pscustomobject]@{ComputerName=$Name;BuildNumber='20348';Caption='Synthetic Windows'})
                New-UpdateAuditSource -Name QFE -Status Observed -Records @([pscustomobject]@{Id=$Kb;State='ReportedByQFE';Description='<script>alert("test")</script>'})
                New-UpdateAuditSource -Name DISM -Status Observed -Records @([pscustomobject]@{Id='Package_for_RollupFix~test';State=$PackageState})
                New-UpdateAuditSource -Name WUAHistory -Status NotRequested
                New-UpdateAuditSource -Name SystemState -Status Partial -Records @([pscustomobject]@{
                    BuildNumber='20348';RegistryBuildNumber='20348';UBR=$Ubr;FullBuild="20348.$Ubr";BuildStatus='Observed';RebootAssessment=$Reboot
                    CBSRebootPending=$signals;WindowsUpdateRebootRequired='NotObserved';PendingFileRenameOperations='NotObserved';PendingFileRenameOperations2='NotObserved';WuaRebootRequired='NotObserved'
                })
            )
        }
    }
    @(
        New-Node 'node-a.example.test' 'NODE-A' 200 KB9999902 Installed NoSelectedSignalObserved
        New-Node 'NODE-B' 'NODE-B' 199 KB9999901 Superseded SignalObserved
        New-Node 'NODE-C' 'NODE-C' 200 KB9999902 Installed NoSelectedSignalObserved
    )
}
$group=[pscustomobject]@{
    ClusterName='FCI-SYNTHETIC <&>'
    Nodes=@(
        [pscustomobject]@{RequestedComputerName='node-a.example.test';ComputerName='NODE-A'}
        [pscustomobject]@{RequestedComputerName='NODE-B';ComputerName='NODE-B'}
        [pscustomobject]@{RequestedComputerName='NODE-C';ComputerName='NODE-C'}
    )
}
$asOf=[datetimeoffset]'2026-02-03T12:00:00Z'
$rows=@(Compare-SqlManiakWindowsUpdateFciNode -Inventory $fixtures -Group $group -AsOfUtc $asOf)
Assert-True ($rows.Count -eq 12) 'all three unordered pairs and four sources'
Assert-True (@($rows | Where-Object { $_.NodeA -eq 'NODE-A' -and $_.NodeB -eq 'NODE-C' -and $_.ComparisonStatus -eq 'SameObserved' }).Count -eq 4) 'all same observations'
$qfe=@($rows | Where-Object { $_.NodeA -eq 'NODE-A' -and $_.NodeB -eq 'NODE-B' -and $_.Source -eq 'QFE' })[0]
Assert-True ($qfe.ComparisonStatus -eq 'DifferentObserved' -and $qfe.OnlyOnA[0] -eq 'KB9999902' -and $qfe.OnlyOnB[0] -eq 'KB9999901') 'QFE exact directional delta'
$dism=@($rows | Where-Object { $_.NodeA -eq 'NODE-A' -and $_.NodeB -eq 'NODE-B' -and $_.Source -eq 'DISM' })[0]
Assert-True ($dism.StateDifferences.Count -eq 1 -and $dism.OnlyOnA.Count -eq 0) 'DISM state delta'
Assert-True (@($rows | Where-Object ComplianceStatus -ne NotAssessed).Count -eq 0) 'no inferred cluster compliance'
$missing=@(Compare-SqlManiakWindowsUpdateFciNode -Inventory @($fixtures[0],$fixtures[1]) -Group $group -AsOfUtc $asOf)
Assert-True (@($missing | Where-Object { $_.Source -eq 'Pair' -and $_.ValueB -eq 'TargetNotCollected' }).Count -eq 2) 'missing node affects pairs'
$reboot=@($rows | Where-Object { $_.NodeA -eq 'NODE-A' -and $_.NodeB -eq 'NODE-B' -and $_.Source -eq 'RebootSignal' })[0]
Assert-True ($reboot.ComparisonStatus -eq 'DifferentObserved' -and $reboot.ValueB -eq 'SignalObserved') 'selected reboot assessment difference'
$saved=$fixtures[0].Sources[1].Records[0]
$fixtures[0].Sources[1].Records=@($saved,$saved);$fixtures[0].Sources[1].RecordCount=2
$ambiguous=@(Compare-SqlManiakWindowsUpdateFciNode -Inventory $fixtures -Group $group -AsOfUtc $asOf)
Assert-True (@($ambiguous | Where-Object Reason -eq AmbiguousRecords).Count -eq 2) 'ambiguous records withheld'
$fixtures[0].Sources[1].Records=@($saved);$fixtures[0].Sources[1].RecordCount=1
$fixtures[0].Sources[4].Records[0].WuaRebootRequired='Unknown'
$rebootUnknown=@(Compare-SqlManiakWindowsUpdateFciNode -Inventory $fixtures -Group $group -AsOfUtc $asOf)
Assert-True (@($rebootUnknown | Where-Object { $_.NodeA -eq 'NODE-A' -and $_.Source -eq 'RebootSignal' -and $_.ComparisonStatus -eq 'NotComparable' }).Count -eq 2) 'contradictory reboot summary withheld'
$fixtures[0].Sources[4].Records[0].WuaRebootRequired='NotObserved'
$fixtures[2].ComputerName='OTHER'
$mismatch=@(Compare-SqlManiakWindowsUpdateFciNode -Inventory $fixtures -Group $group -AsOfUtc $asOf)
Assert-True (@($mismatch | Where-Object ValueB -eq TargetIdentityUnconfirmed).Count -eq 2) 'identity mismatch'
$fixtures[2].ComputerName='NODE-C'
$fixtures[2].StartedUtc='2026-02-03T08:00:00Z'
$fixtures[2].CompletedUtc='2026-02-03T08:02:00Z'
$span=@(Compare-SqlManiakWindowsUpdateFciNode -Inventory $fixtures -Group $group -AsOfUtc $asOf)
Assert-True (@($span | Where-Object Reason -eq ComparisonSpanExceeded).Count -eq 2) 'comparison span'
$stale=@(Compare-SqlManiakWindowsUpdateFciNode -Inventory $fixtures -Group $group -AsOfUtc $asOf -MaxAgeHours 3)
Assert-True (@($stale | Where-Object ValueB -eq ObservationStaleOrInvalid).Count -eq 2) 'stale node'
$fixtures[2].StartedUtc='2026-02-03T10:00:00Z';$fixtures[2].CompletedUtc='2026-02-03T10:02:00Z'
$fixtures[2].Sources[1].Status='Error';$fixtures[2].Sources[1].RecordCount=$null;$fixtures[2].Sources[1].Records=@()
$partial=@(Compare-SqlManiakWindowsUpdateFciNode -Inventory $fixtures -Group $group -AsOfUtc $asOf)
Assert-True (@($partial | Where-Object { $_.NodeB -eq 'NODE-C' -and $_.Source -eq 'QFE' -and $_.ComparisonStatus -eq 'NotComparable' }).Count -eq 2) 'failed QFE not missing KB'
$fixtures[2].Sources[0].Records[0].BuildNumber='26100'
$fixtures[2].Sources[4].Records[0].BuildNumber='26100';$fixtures[2].Sources[4].Records[0].RegistryBuildNumber='26100';$fixtures[2].Sources[4].Records[0].FullBuild='26100.200'
$family=@(Compare-SqlManiakWindowsUpdateFciNode -Inventory $fixtures -Group $group -AsOfUtc $asOf)
Assert-True (@($family | Where-Object Reason -eq BuildFamilyUnconfirmedOrDifferent).Count -eq 4) 'cross-family package comparison withheld'
$dupe=[pscustomobject]@{ClusterName='Duplicate';Nodes=@($group.Nodes[0],$group.Nodes[0])}
Assert-Throws { Compare-SqlManiakWindowsUpdateFciNode -Inventory $fixtures -Group $dupe -AsOfUtc $asOf } 'duplicate physical nodes rejected'
$baseline=Import-SqlManiakWindowsUpdateBaseline -Path ([IO.Path]::GetFullPath((Join-Path $PSScriptRoot 'Fixtures/baseline-synthetic.json')))
$delta=@([pscustomobject]@{Target='NODE-A';Source='QFE';Change='NewlyObserved';Id='KB9999902';BeforeValue=$null;AfterValue='ReportedByQFE';Reason='';ComplianceStatus='NotAssessed'})
$temp=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($temp)
try {
    $htmlPath=Join-Path $temp 'audit.html';$whatifPath=Join-Path $temp 'simulated.html'
    Export-SqlManiakWindowsUpdateHtmlReport -Inventory $fixtures -Baseline $baseline -FciGroup @($group) -SnapshotDelta $delta -AsOfUtc $asOf -Path $htmlPath | Out-Null
    $html=Get-Content -LiteralPath $htmlPath -Raw
    foreach ($label in 'Inventory overview','Source coverage','Baseline compliance','Declared FCI node comparison','Supplied before/after delta','Observed records','NotComparable','Compliant','Unknown','Content-Security-Policy') {
        Assert-True ($html.Contains($label)) "HTML section or status $label"
    }
    Assert-True ($html.Contains('&lt;script&gt;') -and -not $html.Contains('<script>') -and $html.Contains('FCI-SYNTHETIC &lt;&amp;&gt;')) 'HTML text escaped'
    $hash=(Get-FileHash -LiteralPath $htmlPath).Hash
    Assert-Throws { Export-SqlManiakWindowsUpdateHtmlReport -Inventory $fixtures -Path $htmlPath } 'no overwrite'
    Assert-True ((Get-FileHash -LiteralPath $htmlPath).Hash -eq $hash) 'unchanged digest'
    Export-SqlManiakWindowsUpdateHtmlReport -Inventory $fixtures -Path $whatifPath -WhatIf | Out-Null
    Assert-True (-not (Test-Path -LiteralPath $whatifPath)) 'WhatIf'
    $emptyPath=Join-Path $temp 'empty.html'
    Export-SqlManiakWindowsUpdateHtmlReport -Inventory @() -Path $emptyPath -AsOfUtc $asOf | Out-Null
    Assert-True ((Get-Content -LiteralPath $emptyPath -Raw).Contains('NotAssessed')) 'no baseline no compliance'
    Assert-Throws { Export-SqlManiakWindowsUpdateHtmlReport -Inventory $fixtures -Path (Join-Path $temp 'wrong.txt') } 'wrong extension'
} finally { Remove-Item -LiteralPath $temp -Recurse -Force }
'WU-03D: PASS (regression, FCI pair scope, freshness/span, exact evidence delta, uncertainty, escaped HTML, WhatIf, no overwrite)'
