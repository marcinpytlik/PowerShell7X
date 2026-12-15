#Requires -Version 7.6
BeforeAll {
    $root = Split-Path $PSScriptRoot -Parent
    Import-Module (Join-Path $root 'SQLManiak.SPN.Audit.psd1') -Force
}

Describe 'SPN-06 provider isolation and uncertainty' {
    BeforeEach {
        # Default test doubles fail closed, even on a domain-joined machine.
        Mock Test-SpnWindowsPlatform { $true } -ModuleName SQLManiak.SPN.Audit
        Mock Initialize-SpnReadProvider {} -ModuleName SQLManiak.SPN.Audit
        Mock Get-SpnDirectoryRecord { throw 'Unexpected directory provider call' } -ModuleName SQLManiak.SPN.Audit
        Mock Get-SpnDnsAnswer { throw 'Unexpected DNS provider call' } -ModuleName SQLManiak.SPN.Audit
        Mock Connect-SpnTcpEndpoint { throw 'Unexpected TCP provider call' } -ModuleName SQLManiak.SPN.Audit
    }

    It 'does not initialize or call a provider by default' {
        (Resolve-SqlManiakSpnHost -HostName 'alias.example.test').Status | Should -Be 'NotRequested'
        (Get-SqlManiakSpnComputer -HostName 'node.example.test').Status | Should -Be 'NotRequested'
        (Test-SqlManiakSpnEndpoint -HostName 'sql-vnn.example.test' -IPAddress '192.0.2.30' -Port 1520).Status | Should -Be 'NotRequested'
        $record = [pscustomobject]@{ ObjectGUID = '11111111-1111-1111-1111-111111111111'; servicePrincipalName = @('HTTP/alias.example.test') }
        ($record | Get-SqlManiakSpnInventory).ReadStatus | Should -Be 'Observed'
        Should -Invoke Initialize-SpnReadProvider -ModuleName SQLManiak.SPN.Audit -Times 0 -Exactly
        Should -Invoke Get-SpnDirectoryRecord -ModuleName SQLManiak.SPN.Audit -Times 0 -Exactly
        Should -Invoke Get-SpnDnsAnswer -ModuleName SQLManiak.SPN.Audit -Times 0 -Exactly
        Should -Invoke Connect-SpnTcpEndpoint -ModuleName SQLManiak.SPN.Audit -Times 0 -Exactly
    }

    It 'preserves denied inventory access as an error without exception details' {
        Mock Get-SpnDirectoryRecord {
            Write-Error -Message 'synthetic-private-exception' -Category PermissionDenied -ErrorAction Stop
        } -ModuleName SQLManiak.SPN.Audit
        $result = Get-SqlManiakSpnInventory -Account 'svc-lab' -Server 'dc.example.test' -SearchBase 'DC=example,DC=test'
        $result.ReadStatus | Should -Be 'Error'
        $result.Reason | Should -Be 'AccessDenied'
        $result.SpnReadStatus | Should -Be 'Unknown'
        $result.Delegation.TrustedForDelegation | Should -BeNullOrEmpty
        ($result | ConvertTo-Json -Depth 10) | Should -Not -Match 'synthetic-private-exception'
        Should -Invoke Get-SpnDirectoryRecord -ModuleName SQLManiak.SPN.Audit -Times 1 -Exactly
    }

    It 'escapes LDAP filter metacharacters and retains exact scope' {
        Mock Get-SpnDirectoryRecord {} -ModuleName SQLManiak.SPN.Audit
        $result = Get-SqlManiakSpnInventory -Account 'lab*)(x\y' -Server 'dc.example.test' -SearchBase 'OU=Lab,DC=example,DC=test'
        $result.Reason | Should -Be 'NoVisibleMatch'
        Should -Invoke Get-SpnDirectoryRecord -ModuleName SQLManiak.SPN.Audit -Times 1 -Exactly -ParameterFilter {
            $Filter.Contains('(sAMAccountName=lab\2a\29\28x\5cy)') -and
            $Server -eq 'dc.example.test' -and $SearchBase -eq 'OU=Lab,DC=example,DC=test'
        }
    }

    It 'distinguishes a computer ACL failure from a missing visible match' {
        Mock Get-SpnDirectoryRecord {
            Write-Error -Message 'synthetic ACL denial' -Category PermissionDenied -ErrorAction Stop
        } -ModuleName SQLManiak.SPN.Audit
        $result = Get-SqlManiakSpnComputer -HostName 'node.example.test' -Server 'dc.example.test' -SearchBase 'DC=example,DC=test' -Live
        $result.Status | Should -Be 'Error'
        $result.Reason | Should -Be 'AccessDenied'
        $result.Details.MatchCount | Should -BeNullOrEmpty
    }

    It 'treats a failed DNS query as Error, not nonexistence' {
        Mock Get-SpnDnsAnswer { throw 'synthetic DNS failure' } -ModuleName SQLManiak.SPN.Audit
        $result = Resolve-SqlManiakSpnHost -HostName 'missing.example.test' -Live
        $result.Status | Should -Be 'Error'
        $result.Reason | Should -Be 'DnsQueryFailed'
        @($result.Details.Queries).Count | Should -Be 2
        Should -Invoke Get-SpnDnsAnswer -ModuleName SQLManiak.SPN.Audit -Times 2 -Exactly
    }

    It 'retains a CNAME answer and a partial DNS failure for an FCI label' {
        Mock Get-SpnDnsAnswer {
            [pscustomobject]@{ Section = 'Answer'; Name = 'sql-vnn.example.test'; Type = 'CNAME'; NameHost = 'node.example.test' }
        } -ModuleName SQLManiak.SPN.Audit -ParameterFilter { $Type -eq 'A' }
        $result = Resolve-SqlManiakSpnHost -HostName 'sql-vnn.example.test' -Live
        $result.Status | Should -Be 'Observed'
        $result.Reason | Should -Be 'PartialDnsQuery'
        $result.Details.Aliases[0].Target | Should -Be 'node.example.test'
        Should -Invoke Get-SpnDnsAnswer -ModuleName SQLManiak.SPN.Audit -Times 2 -Exactly
    }

    It 'maps cancellation to unknown and forwards the exact approved endpoint' {
        Mock Connect-SpnTcpEndpoint { throw [System.OperationCanceledException]::new() } -ModuleName SQLManiak.SPN.Audit
        $result = Test-SqlManiakSpnEndpoint -HostName 'sql-vnn.example.test' -IPAddress '192.0.2.30' -Port 1520 -TimeoutMilliseconds 250 -Live
        $result.Status | Should -Be 'Unknown'
        $result.Reason | Should -Be 'TimeoutOrCanceled'
        Should -Invoke Connect-SpnTcpEndpoint -ModuleName SQLManiak.SPN.Audit -Times 1 -Exactly -ParameterFilter {
            $Target.ToString() -eq '192.0.2.30' -and $Port -eq 1520 -and $TimeoutMilliseconds -eq 250
        }
    }

    It 'rejects malformed probe inputs before any provider calls' {
        { Get-SqlManiakSpnComputer -HostName 'bad*name' -Live } | Should -Throw
        { Test-SqlManiakSpnEndpoint -HostName 'node.example.test' -IPAddress 'node.example.test' -Port 1520 -Live } | Should -Throw
        { Test-SqlManiakSpnEndpoint -HostName 'node.example.test' -IPAddress '192.0.2.30' -Port 1520 -TimeoutMilliseconds 99 -Live } | Should -Throw
        Should -Invoke Get-SpnDirectoryRecord -ModuleName SQLManiak.SPN.Audit -Times 0 -Exactly
        Should -Invoke Connect-SpnTcpEndpoint -ModuleName SQLManiak.SPN.Audit -Times 0 -Exactly
    }

    It 'does not infer removal for absent or timed-out FCI endpoints' {
        $record = [pscustomobject]@{
            ObjectGUID = '11111111-1111-1111-1111-111111111111'
            servicePrincipalName = @('MSSQLSvc/sql-vnn.example.test:1520')
        }
        $inventory = $record | Get-SqlManiakSpnInventory
        $observations = @(
            [pscustomobject]@{ Kind = 'TCP'; HostName = 'sql-vnn.example.test'; Status = 'Unknown'; Details = @{ Port = 1520 } }
            [pscustomobject]@{ Kind = 'DNS'; HostName = 'sql-vnn.example.test'; Status = 'Error'; Details = @{} }
            [pscustomobject]@{ Kind = 'ADComputer'; HostName = 'sql-vnn.example.test'; Status = 'NotObserved'; Details = @{} }
            [pscustomobject]@{ Kind = 'DNS'; HostName = 'node.example.test'; Status = 'Observed'; Details = @{} }
        )
        $result = $inventory | Get-SqlManiakSpnEvidence -Observation $observations | Get-SqlManiakSpnClassification
        $result.EvidenceCount | Should -Be 3
        $result.Decision | Should -Be 'INVESTIGATE'
        $result.AdModificationAuthorized | Should -BeFalse
    }
}

Describe 'SPN-06 local artifact boundary' {
    BeforeAll {
        $rows = @([pscustomobject]@{
            ObjectGUID = '11111111-1111-1111-1111-111111111111'
            servicePrincipalName = @('HTTP/lab.example.test')
        } | Get-SqlManiakSpnInventory)
    }

    It 'rejects relative, UNC, wrong-extension and nonexistent destinations' {
        { $rows | Export-SqlManiakSpnSnapshot -Path 'relative.json' } | Should -Throw
        { $rows | Export-SqlManiakSpnSnapshot -Path '\\example.test\share\snapshot.json' } | Should -Throw
        { $rows | Export-SqlManiakSpnSnapshot -Path (Join-Path $TestDrive 'wrong.txt') } | Should -Throw
        { $rows | Export-SqlManiakSpnSnapshot -Path (Join-Path $TestDrive 'missing/snapshot.json') } | Should -Throw
    }

    It 'rejects Windows alternate data streams' -Skip:(-not $IsWindows) {
        $path = (Join-Path $TestDrive 'base.json') + ':audit.json'
        { $rows | Export-SqlManiakSpnSnapshot -Path $path } | Should -Throw '*alternate data streams*'
    }

    It 'does not create a snapshot under WhatIf' {
        $path = Join-Path $TestDrive 'simulated.json'
        $rows | Export-SqlManiakSpnSnapshot -Path $path -WhatIf
        Test-Path -LiteralPath $path | Should -BeFalse
    }

    It 'refuses a second write and preserves the digest' {
        $path = Join-Path $TestDrive 'snapshot.json'
        $artifact = $rows | Export-SqlManiakSpnSnapshot -Path $path
        { $rows | Export-SqlManiakSpnSnapshot -Path $path } | Should -Throw
        (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash | Should -BeExactly $artifact.SHA256
    }
}
