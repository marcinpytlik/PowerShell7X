#Requires -Version 7.4
BeforeAll {
    $root=Split-Path $PSScriptRoot -Parent
    Import-Module (Join-Path $root 'SQLManiak.Windows.UpdateAudit.psd1') -Force
}
Describe 'WU-04A collection isolation' {
    It 'rejects false Local before provider access' {
        InModuleScope SQLManiak.Windows.UpdateAudit {
            Mock Get-UpdateAuditTargetInventory {throw 'Unexpected provider'}
            {Get-SqlManiakWindowsUpdateInventory -Local:$false} | Should -Throw
            Should -Invoke Get-UpdateAuditTargetInventory -Times 0 -Exactly
        }
    }
    It 'rejects duplicate batch targets before opening sessions' {
        InModuleScope SQLManiak.Windows.UpdateAudit {
            Mock New-PSSession {throw 'Unexpected connection'}
            {Get-SqlManiakWindowsUpdateBatch -ComputerName 'node.test','NODE.TEST'} | Should -Throw
            Should -Invoke New-PSSession -Times 0 -Exactly
        }
    }
    It 'does not request optional providers on a default local collection' {
        InModuleScope SQLManiak.Windows.UpdateAudit {
            Mock Invoke-UpdateAuditSource {New-UpdateAuditSource -Name $Name -Status Observed -Records @()}
            Mock Get-UpdateAuditWuaHistory {throw 'Unexpected WUA'}
            Mock Get-UpdateAuditSystemState {throw 'Unexpected state'}
            $result=Get-UpdateAuditTargetInventory -TargetCimSession $null -IncludePackages $false -IncludeHistory $false -IncludeSystemState $false -HistoryLimit 10 -OperationTimeoutSec 5
            @($result.Sources | Where-Object Status -eq NotRequested).Count | Should -Be 2
            Should -Invoke Invoke-UpdateAuditSource -Times 2 -Exactly
            Should -Invoke Get-UpdateAuditWuaHistory -Times 0 -Exactly
            Should -Invoke Get-UpdateAuditSystemState -Times 0 -Exactly
        }
    }
    It 'separates the CIM requested alias and OS-reported computer' {
        InModuleScope SQLManiak.Windows.UpdateAudit {
            Mock Invoke-UpdateAuditSource {New-UpdateAuditSource -Name $Name -Status Observed -Records @()}
            Mock Invoke-UpdateAuditSource {
                New-UpdateAuditSource -Name OperatingSystem -Status Observed -Records @([pscustomobject]@{ComputerName='NODE01'})
            } -ParameterFilter {$Name -eq 'OperatingSystem'}
            # Synthetic object passed only to private helper; mocked read blocks never execute.
            $result=Get-UpdateAuditTargetInventory -TargetCimSession ([pscustomobject]@{ComputerName='alias.example.test'}) -IncludePackages $false -IncludeHistory $false -IncludeSystemState $false -HistoryLimit 10 -OperationTimeoutSec 5
            $result.RequestedComputerName | Should -Be 'alias.example.test'
            $result.ComputerName | Should -Be 'NODE01'
            Should -Invoke Invoke-UpdateAuditSource -Times 2 -Exactly
        }
    }
    It 'does not turn a CIM alias into observed identity when OS access fails' {
        InModuleScope SQLManiak.Windows.UpdateAudit {
            Mock Invoke-UpdateAuditSource {New-UpdateAuditSource -Name $Name -Status Observed -Records @()}
            Mock Invoke-UpdateAuditSource {New-UpdateAuditSource -Name OperatingSystem -Status Error -Reason AccessDenied} -ParameterFilter {$Name -eq 'OperatingSystem'}
            $result=Get-UpdateAuditTargetInventory -TargetCimSession ([pscustomobject]@{ComputerName='alias.example.test'}) -IncludePackages $false -IncludeHistory $false -IncludeSystemState $false -HistoryLimit 10 -OperationTimeoutSec 5
            $result.ComputerName | Should -BeNullOrEmpty
            (Get-UpdateAuditSnapshotKey $result) | Should -Be 'alias.example.test'
            $result.Sources[0].RecordCount | Should -BeNullOrEmpty
        }
    }
    It 'sanitizes access-denied source exceptions' {
        InModuleScope SQLManiak.Windows.UpdateAudit {
            $result=Invoke-UpdateAuditSource -Name QFE -Read {Write-Error -Message 'synthetic secret detail' -Category PermissionDenied -ErrorAction Stop}
            $result.Status | Should -Be 'Error'
            $result.Reason | Should -Be 'AccessDenied'
            ($result | ConvertTo-Json -Depth 10) | Should -Not -Match 'synthetic secret detail'
        }
    }
    It 'preserves WUA creation failure without exception detail' {
        InModuleScope SQLManiak.Windows.UpdateAudit {
            Mock New-Object {throw 'synthetic secret COM detail'}
            $result=Get-UpdateAuditWuaHistory -Limit 5
            $result.Status | Should -Be 'Error'
            $result.RecordCount | Should -BeNullOrEmpty
            ($result | ConvertTo-Json -Depth 10) | Should -Not -Match 'synthetic secret COM detail'
            Should -Invoke New-Object -Times 1 -Exactly -ParameterFilter {$ComObject -eq 'Microsoft.Update.Session'}
        }
    }
    It 'preserves an observed empty history without querying items' {
        InModuleScope SQLManiak.Windows.UpdateAudit {
            Mock New-Object {
                $obj=[pscustomobject]@{}
                $obj | Add-Member -MemberType ScriptMethod -Name CreateUpdateSearcher -Value {
                    $searcher=[pscustomobject]@{}
                    $searcher | Add-Member -MemberType ScriptMethod -Name GetTotalHistoryCount -Value {0}
                    $searcher | Add-Member -MemberType ScriptMethod -Name QueryHistory -Value {throw 'Unexpected history query'}
                    $searcher
                }
                $obj
            }
            $result=Get-UpdateAuditWuaHistory -Limit 5
            $result.Status | Should -Be 'Observed'
            $result.RecordCount | Should -Be 0
            $result.TotalAvailable | Should -Be 0
        }
    }
}
Describe 'WU-04A evidence and artifact boundary' {
    It 'rejects a string protocol version rather than coercing it' {
        InModuleScope SQLManiak.Windows.UpdateAudit {
            $expected=Get-UpdateAuditExpectedRemoteSources -IncludePackages $false -IncludeHistory $false -IncludeSystemState $false
            $json='{"ProtocolVersion":"1","Result":"UnsupportedTarget","TargetPowerShellVersion":"5.1","TargetPSEdition":"Desktop"}'
            $result=ConvertFrom-UpdateAuditRemoteEnvelope -Payload @($json) -Expected $expected -RequestedComputerName 'node.test' -CollectorStartedUtc '2026-02-01T00:00:00Z' -CollectorCompletedUtc '2026-02-01T00:00:01Z'
            $result.CollectionReason | Should -Be 'InvalidRemoteResult'
            $result.ComputerName | Should -BeNullOrEmpty
        }
    }
    It 'rejects null entries in an observed remote record array' {
        InModuleScope SQLManiak.Windows.UpdateAudit {
            $expected=Get-UpdateAuditExpectedRemoteSources -IncludePackages $false -IncludeHistory $false -IncludeSystemState $false
            $snapshot=[pscustomobject]@{SchemaVersion=1;ComputerName='NODE';StartedUtc='2026-02-01T00:00:00Z';CompletedUtc='2026-02-01T00:00:01Z';ComplianceStatus='NotAssessed'
                Sources=@(
                    New-UpdateAuditSource -Name OperatingSystem -Status Observed -Records @()
                    New-UpdateAuditSource -Name QFE -Status Observed -Records @($null)
                    New-UpdateAuditSource -Name DISM -Status NotRequested
                    New-UpdateAuditSource -Name WUAHistory -Status NotRequested
                )
            }
            $json=[pscustomobject]@{ProtocolVersion=1;Result='Collected';TargetPowerShellVersion='5.1';TargetPSEdition='Desktop';Snapshot=$snapshot} | ConvertTo-Json -Depth 20 -Compress
            $result=ConvertFrom-UpdateAuditRemoteEnvelope -Payload @($json) -Expected $expected -RequestedComputerName 'node.test' -CollectorStartedUtc '2026-02-01T00:00:00Z' -CollectorCompletedUtc '2026-02-01T00:00:01Z'
            $result.CollectionReason | Should -Be 'InvalidRemoteResult'
        }
    }
    It 'preserves CSV formula mitigation' {
        InModuleScope SQLManiak.Windows.UpdateAudit {
            (Protect-UpdateAuditCsvValue '=1+1') | Should -Be "'=1+1"
            (Protect-UpdateAuditCsvValue 'KB9999999') | Should -Be 'KB9999999'
        }
    }
    It 'shows NotReported for absent local collection summary' {
        $module=Get-Module SQLManiak.Windows.UpdateAudit
        $fixture=& $module {
            [pscustomobject]@{SchemaVersion=1;ComputerName='NODE';StartedUtc='2026-02-01T00:00:00Z';CompletedUtc='2026-02-01T00:00:01Z';ComplianceStatus='NotAssessed'
                Sources=@(
                    New-UpdateAuditSource -Name OperatingSystem -Status Observed -Records @()
                    New-UpdateAuditSource -Name QFE -Status Observed -Records @()
                    New-UpdateAuditSource -Name DISM -Status NotRequested
                    New-UpdateAuditSource -Name WUAHistory -Status NotRequested
                )
            }
        }
        $path=Join-Path $TestDrive 'summary.html'
        Export-SqlManiakWindowsUpdateHtmlReport -Inventory @($fixture) -Path $path | Out-Null
        (Get-Content -LiteralPath $path -Raw) | Should -Match '<td>NotReported</td>'
    }
}
