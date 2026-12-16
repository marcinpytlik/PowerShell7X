# Synthetic only. No live collection or update operations.
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-WU02C.ps1')
$module=Import-Module (Join-Path $PSScriptRoot '../SQLManiak.Windows.UpdateAudit.psd1') -Force -PassThru
function Assert-True([bool]$Condition,[string]$Label) { if (-not $Condition) { throw "FAILED: $Label" } }
function Assert-Throws([scriptblock]$Action,[string]$Label) {
    $caught=$false
    try { & $Action | Out-Null } catch { $caught=$true }
    Assert-True $caught $Label
}
$fixtures=& $module {
    function New-Fixture([string]$Name,[bool]$After,[bool]$Failed) {
        $when=if ($After) {'2026-02-02T00:00:00Z'} else {'2026-02-01T00:00:00Z'}
        $id=if ($After) {'KB5000002'} else {'KB5000001'}
        $state=if ($After) {'Superseded'} else {'Installed'}
        $build=if ($After) {'20348.200'} else {'20348.100'}
        $qfe=if ($Failed) { New-UpdateAuditSource -Name QFE -Status Error -Reason ReadFailed } else {
            New-UpdateAuditSource -Name QFE -Status Observed -Records @([pscustomobject]@{Id=$id;State='ReportedByQFE'})
        }
        [pscustomobject]@{
            SchemaVersion=1;ComputerName=$Name;StartedUtc=$when;CompletedUtc=$when;ComplianceStatus='NotAssessed'
            Sources=@(
                New-UpdateAuditSource -Name OperatingSystem -Status Observed -Records @([pscustomobject]@{BuildNumber='20348'})
                $qfe
                New-UpdateAuditSource -Name DISM -Status Observed -Records @([pscustomobject]@{Id='Package_for_RollupFix~test';State=$state})
                New-UpdateAuditSource -Name WUAHistory -Status NotRequested
                New-UpdateAuditSource -Name SystemState -Status Partial -Records @([pscustomobject]@{BuildStatus='Observed';FullBuild=$build;WuaRebootRequired='Unknown'})
            )
        }
    }
    [pscustomobject]@{
        Before=@((New-Fixture 'node-a' $false $false),(New-Fixture 'node-b' $false $false),(New-Fixture 'node-old' $false $false))
        After=@((New-Fixture 'NODE-A' $true $false),(New-Fixture 'node-b' $true $true),(New-Fixture 'node-new' $true $false))
    }
}
foreach ($name in 'Export-SqlManiakWindowsUpdateSnapshot','Import-SqlManiakWindowsUpdateSnapshot','Compare-SqlManiakWindowsUpdateSnapshot') {
    Assert-True ($null -ne (Get-Command $name -Module SQLManiak.Windows.UpdateAudit)) "export $name"
}
$temp=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($temp)
try {
    $p1=Join-Path $temp 'before.json';$p2=Join-Path $temp 'after.json';$p3=Join-Path $temp 'whatif.json';$p4=Join-Path $temp 'tampered.json'
    $fixtures.Before | Export-SqlManiakWindowsUpdateSnapshot -Path $p1 | Out-Null
    Export-SqlManiakWindowsUpdateSnapshot -Inventory $fixtures.After -Path $p2 | Out-Null
    $before=Import-SqlManiakWindowsUpdateSnapshot -Path $p1
    $after=Import-SqlManiakWindowsUpdateSnapshot -Path $p2
    Assert-True ($before.Inventory.Count -eq 3 -and $after.Inventory[1].Sources[1].Status -eq 'Error' -and $null -eq $after.Inventory[1].Sources[1].RecordCount) 'round trip preserves uncertainty'
    $rows=@(Compare-SqlManiakWindowsUpdateSnapshot -Before $before -After $after)
    Assert-True (@($rows | Where-Object { $_.Target -eq 'node-a' -and $_.Change -eq 'NewlyObserved' -and $_.Id -eq 'KB5000002' }).Count -eq 1) 'new QFE'
    Assert-True (@($rows | Where-Object { $_.Target -eq 'node-a' -and $_.Change -eq 'NoLongerObserved' -and $_.Id -eq 'KB5000001' }).Count -eq 1) 'missing observation'
    Assert-True (@($rows | Where-Object { $_.Target -eq 'node-a' -and $_.Change -eq 'StateChanged' -and $_.AfterValue -eq 'Superseded' }).Count -eq 1) 'DISM state'
    Assert-True (@($rows | Where-Object { $_.Target -eq 'node-a' -and $_.Change -eq 'BuildChanged' -and $_.AfterValue -eq '20348.200' }).Count -eq 1) 'known build despite unrelated uncertainty'
    Assert-True (@($rows | Where-Object { $_.Target -eq 'node-b' -and $_.Source -eq 'QFE' -and $_.Change -eq 'NotComparable' }).Count -eq 1) 'failed source not absence'
    Assert-True (@($rows | Where-Object Change -eq 'TargetOnlyBefore').Count -eq 1) 'removed from scope'
    Assert-True (@($rows | Where-Object Change -eq 'TargetOnlyAfter').Count -eq 1) 'added to scope'
    Assert-True (@($rows | Where-Object ComplianceStatus -ne 'NotAssessed').Count -eq 0) 'no compliance inference'
    $same=@(Compare-SqlManiakWindowsUpdateSnapshot -Before $before -After $before)
    Assert-True ($same.Count -eq 9 -and @($same | Where-Object Change -ne 'NoChange').Count -eq 0) 'identical observations'
    $reverse=@(Compare-SqlManiakWindowsUpdateSnapshot -Before $after -After $before)
    Assert-True (@($reverse | Where-Object Reason -eq 'InvalidObservationOrder').Count -eq 2) 'reverse observations withheld'
    $envelope=Get-Content -LiteralPath $p1 -Raw | ConvertFrom-Json
    $envelope.PayloadJson=$envelope.PayloadJson.Replace('KB5000001','KB5000999')
    $envelope | ConvertTo-Json -Compress | Set-Content -LiteralPath $p4 -Encoding utf8NoBOM
    Assert-Throws { Import-SqlManiakWindowsUpdateSnapshot -Path $p4 } 'checksum detects change'
    $hash=(Get-FileHash -LiteralPath $p1).Hash
    Assert-Throws { $fixtures.Before | Export-SqlManiakWindowsUpdateSnapshot -Path $p1 } 'no overwrite'
    Assert-True ((Get-FileHash -LiteralPath $p1).Hash -eq $hash) 'original preserved'
    $fixtures.Before | Export-SqlManiakWindowsUpdateSnapshot -Path $p3 -WhatIf | Out-Null
    Assert-True (-not (Test-Path -LiteralPath $p3)) 'WhatIf'
    Assert-Throws { @($fixtures.Before[0],$fixtures.Before[0]) | Export-SqlManiakWindowsUpdateSnapshot -Path $p3 } 'duplicate targets'
    $fixtures.Before[0].Sources[1].RecordCount=5
    Assert-Throws { $fixtures.Before | Export-SqlManiakWindowsUpdateSnapshot -Path $p3 } 'malformed source count'
    $after.Inventory[0].Sources[1].Records=@($after.Inventory[0].Sources[1].Records[0],$after.Inventory[0].Sources[1].Records[0])
    $after.Inventory[0].Sources[1].RecordCount=2
    $ambiguous=@(Compare-SqlManiakWindowsUpdateSnapshot -Before $before -After $after)
    Assert-True (@($ambiguous | Where-Object Reason -eq 'AmbiguousRecords').Count -eq 1) 'duplicate ID withheld'
} finally { Remove-Item -LiteralPath $temp -Recurse -Force }
'WU-03AB: PASS (regression, versioned snapshot, checksum, safe write, exact observation delta, uncertainty)'
