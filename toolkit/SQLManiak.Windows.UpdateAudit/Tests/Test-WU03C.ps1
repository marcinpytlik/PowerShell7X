# Synthetic only; all KBs and build floors are fictitious policy inputs.
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-WU03AB.ps1')
$module=Import-Module (Join-Path $PSScriptRoot '../SQLManiak.Windows.UpdateAudit.psd1') -Force -PassThru
function Assert-True([bool]$Condition,[string]$Label) { if (-not $Condition) { throw "FAILED: $Label" } }
function Assert-Throws([scriptblock]$Action,[string]$Label) {
    $caught=$false
    try { & $Action | Out-Null } catch { $caught=$true }
    Assert-True $caught $Label
}
$path=Join-Path $PSScriptRoot 'Fixtures/baseline-synthetic.json'
$baseline=Import-SqlManiakWindowsUpdateBaseline -Path ([IO.Path]::GetFullPath($path))
$asOf=[datetimeoffset]'2026-02-03T12:00:00Z'
$fixtures=& $module {
    function New-ComplianceFixture([string]$Request,[string]$Name,[int]$Build,[int]$Ubr,[string]$Kb,[string]$Signal,[string]$QfeStatus='Observed') {
        $qfe=if ($QfeStatus -eq 'Error') { New-UpdateAuditSource -Name QFE -Status Error -Reason ReadFailed }
        else {
            $records=@()
            if ($Kb) { $records=@([pscustomobject]@{Id=$Kb;State='ReportedByQFE'}) }
            New-UpdateAuditSource -Name QFE -Status Observed -Records $records
        }
        [pscustomobject]@{
            SchemaVersion=1;RequestedComputerName=$Request;ComputerName=$Name;StartedUtc='2026-02-03T10:00:00Z'
            CompletedUtc='2026-02-03T10:01:00Z';ComplianceStatus='NotAssessed'
            Sources=@(
                New-UpdateAuditSource -Name OperatingSystem -Status Observed -Records @([pscustomobject]@{BuildNumber=[string]$Build})
                $qfe
                New-UpdateAuditSource -Name DISM -Status Observed -Records @([pscustomobject]@{Id='Package_for_KB9999901';State='Superseded'})
                New-UpdateAuditSource -Name WUAHistory -Status Observed -Records @([pscustomobject]@{Id='KB9999901';State='HistoricalEvent';ResultCode=2})
                New-UpdateAuditSource -Name SystemState -Status Partial -Records @([pscustomobject]@{BuildStatus='Observed';FullBuild="$Build.$Ubr";BuildNumber=[string]$Build;RegistryBuildNumber=[string]$Build;UBR=$Ubr;RebootAssessment=$Signal;CBSRebootPending='NotObserved';WindowsUpdateRebootRequired='NotObserved';PendingFileRenameOperations='NotObserved';PendingFileRenameOperations2='NotObserved';WuaRebootRequired='NotObserved'})
            )
        }
    }
    @(
        New-ComplianceFixture 'node-a.example.test' 'NODE-A' 20348 200 KB9999902 NoSelectedSignalObserved
        New-ComplianceFixture 'NODE-B' 'NODE-B' 20348 199 KB9999901 NoSelectedSignalObserved
        New-ComplianceFixture 'NODE-EXTRA' 'NODE-EXTRA' 20348 201 KB9999901 NoSelectedSignalObserved
    )
}
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc $asOf)
Assert-True ($results.Count -eq 4) 'one row per scope target plus extra'
Assert-True ($results[0].ComplianceStatus -eq 'Compliant' -and $results[0].Rules[1].Reason -eq 'ApprovedReplacementObserved') 'explicit replacement and exact alias mapping'
Assert-True ($results[1].ComplianceStatus -eq 'Unknown' -and $results[1].Rules[0].ExceptionApplied -and $results[1].Rules[0].OriginalStatus -eq 'NonCompliant') 'exception not compliance'
Assert-True ($results[1].Rules[1].Reason -eq 'RequiredKbObserved') 'exact KB evidence'
Assert-True ($results[2].Reason -eq 'TargetNotCollected' -and $results[2].ComplianceStatus -eq 'Unknown') 'missing scoped target'
Assert-True ($results[3].Reason -eq 'OutsideBaselineScope') 'extra scope'
Assert-True ($fixtures[0].ComplianceStatus -eq 'NotAssessed') 'inventory not modified'
$baseline.Exceptions=@()
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc $asOf)
Assert-True ($results[1].ComplianceStatus -eq 'NonCompliant' -and $results[1].Rules[0].Reason -eq 'BelowMinimum') 'lower UBR'
$fixtures[0].Sources[4].Records[0].WuaRebootRequired='Unknown'
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc $asOf)
Assert-True ($results[0].Rules[2].Status -eq 'Unknown') 'conflicting no-reboot summary withheld'
$fixtures[0].Sources[4].Records[0].WuaRebootRequired='NotObserved'
$duplicate=$fixtures[0].Sources[1].Records[0]
$fixtures[0].Sources[1].Records=@($duplicate,$duplicate);$fixtures[0].Sources[1].RecordCount=2
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc $asOf)
Assert-True ($results[0].Rules[1].Reason -eq 'AmbiguousQfeRecord') 'ambiguous KB evidence withheld'
# Missing KB cannot be rescued by successful WUA history or superseded DISM.
$fixtures[0].Sources[1].Records=@();$fixtures[0].Sources[1].RecordCount=0
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc $asOf)
Assert-True ($results[0].ComplianceStatus -eq 'Unknown' -and $results[0].Rules[1].Reason -eq 'NoPositiveKbEvidence') 'QFE empty is not proof of missing patch'
$fixtures[0].Sources[1].Status='Error';$fixtures[0].Sources[1].RecordCount=$null
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc $asOf)
Assert-True ($results[0].Rules[1].Reason -eq 'QfeUnavailable') 'QFE error'
$fixtures[0].Sources[4].Records[0].RebootAssessment='SignalObserved'
$fixtures[0].Sources[4].Records[0].CBSRebootPending='Observed'
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc $asOf)
Assert-True ($results[0].ComplianceStatus -eq 'NonCompliant' -and $results[0].Rules[2].Reason -eq 'RebootSignalObserved') 'known failure dominates unknown'
$fixtures[0].Sources[4].Records[0].RebootAssessment='Unknown'
$fixtures[0].Sources[4].Records[0].CBSRebootPending='Unknown'
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc $asOf)
Assert-True ($results[0].Rules[2].Status -eq 'Unknown') 'unknown reboot evidence'
$fixtures[0].Sources[0].Records[0].BuildNumber='26100';$fixtures[0].Sources[4].Records[0].FullBuild='26100.9999'
$fixtures[0].Sources[4].Records[0].BuildNumber='26100';$fixtures[0].Sources[4].Records[0].RegistryBuildNumber='26100';$fixtures[0].Sources[4].Records[0].UBR=9999
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc $asOf)
Assert-True ($results[0].ComplianceStatus -eq 'Unknown' -and $results[0].Rules[0].Reason -eq 'BuildFamilyMismatch') 'no cross-build numeric comparison'
$fixtures[0].ComputerName='OTHER'
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc $asOf)
Assert-True ($results[0].Reason -eq 'TargetIdentityUnconfirmed') 'observed identity mismatch'
$fixtures[0].ComputerName='NODE-A'
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc ([datetimeoffset]'2026-02-05T00:00:00Z'))
Assert-True ($results[0].Reason -eq 'ObservationStaleOrInvalid') 'stale evidence'
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc ([datetimeoffset]'2026-02-03T09:00:00Z'))
Assert-True ($results[0].Reason -eq 'ObservationStaleOrInvalid') 'future evidence'
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc ([datetimeoffset]'2026-03-01T00:00:00Z'))
Assert-True ($results[0].Reason -eq 'BaselineNotEffective') 'exclusive expiry'
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory @() -Baseline $baseline -AsOfUtc $asOf)
Assert-True ($results.Count -eq 3 -and @($results | Where-Object Reason -ne TargetNotCollected).Count -eq 0) 'empty collection explicit missing targets'
$baseline=Import-SqlManiakWindowsUpdateBaseline -Path ([IO.Path]::GetFullPath($path))
$fixtures[1].StartedUtc='2026-02-04T01:00:00Z';$fixtures[1].CompletedUtc='2026-02-04T01:01:00Z'
$results=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc ([datetimeoffset]'2026-02-04T02:00:00Z'))
Assert-True ($results[1].ComplianceStatus -eq 'NonCompliant' -and -not $results[1].Rules[0].ExceptionApplied) 'expired exception ignored'
$baseline.Targets=@($baseline.Targets[0],$baseline.Targets[0])
Assert-Throws { Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc $asOf } 'duplicate scope rejected'
$baseline=Import-SqlManiakWindowsUpdateBaseline -Path ([IO.Path]::GetFullPath($path))
$baseline.MinimumUBR='200'
Assert-Throws { Test-SqlManiakWindowsUpdateCompliance -Inventory $fixtures -Baseline $baseline -AsOfUtc $asOf } 'malformed floor rejected'
'WU-03C: PASS (scope, freshness, exact build floor, positive KB evidence, explicit replacement, reboot signals, exceptions, uncertainty)'
