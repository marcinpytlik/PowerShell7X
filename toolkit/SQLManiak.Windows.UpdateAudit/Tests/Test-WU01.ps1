# No live calls. PowerShell 7.4+ on Windows.
$ErrorActionPreference = 'Stop'
$modulePath = Join-Path $PSScriptRoot '../SQLManiak.Windows.UpdateAudit.psd1'
$module = Import-Module $modulePath -Force -PassThru
function Assert-True([bool] $Condition, [string] $Label) {
    if (-not $Condition) { throw "FAILED: $Label" }
}
$functions = @(Get-Command -Module SQLManiak.Windows.UpdateAudit | Select-Object -ExpandProperty Name | Sort-Object)
Assert-True ($functions.Count -eq 10) 'exports'
Assert-True ($functions -contains 'Get-SqlManiakWindowsUpdateBatch') 'batch export'
Assert-True ($functions -contains 'Get-SqlManiakWindowsUpdateInventory') 'inventory export'
Assert-True ($functions -contains 'Export-SqlManiakWindowsUpdateReport') 'report export'
$fixture = & $module {
    $qfe = ConvertTo-UpdateAuditRecord -Source QFE -Record ([pscustomobject]@{
        HotFixID='KB5000001'; Description='=Untrusted formula'; InstalledOn='01/02/2026'
    })
    $typed = ConvertTo-UpdateAuditRecord -Source QFE -Record ([pscustomobject]@{
        HotFixID='KB5000002'; Description='Security Update'; InstalledOn=[datetime]'2026-02-01'
    })
    $dism = ConvertTo-UpdateAuditRecord -Source DISM -Record ([pscustomobject]@{
        PackageName='Package_for_RollupFix~test'; PackageState='Superseded'; ReleaseType='Update'; InstallTime='2026-02-01'
    })
    $history = ConvertTo-UpdateAuditRecord -Source WUAHistory -Record ([pscustomobject]@{
        UpdateIdentity=[pscustomobject]@{UpdateID='test-guid';RevisionNumber=4};Title='KB5000001';Date=[datetime]'2026-02-01';Operation=2;ResultCode=2;HResult=0
    })
    $os = ConvertTo-UpdateAuditRecord -Source OperatingSystem -Record ([pscustomobject]@{
        CSName='TEST01'; Caption='Windows Server (synthetic)'; Version='10.0.20348'; BuildNumber='20348'; OSArchitecture='64-bit'
    })
    [pscustomobject]@{
        SchemaVersion=1;ComputerName='test01.example.test';StartedUtc='2026-02-01T00:00:00Z';CompletedUtc='2026-02-01T00:01:00Z';ComplianceStatus='NotAssessed'
        Sources=@(
            New-UpdateAuditSource -Name OperatingSystem -Status Observed -Records @($os)
            New-UpdateAuditSource -Name QFE -Status Observed -Records @($qfe,$typed)
            New-UpdateAuditSource -Name DISM -Status Observed -Records @($dism)
            New-UpdateAuditSource -Name WUAHistory -Status Partial -Reason LimitedOrChangedHistory -Records @($history) -TotalAvailable 4
        )
    }
}
Assert-True ($fixture.Sources[1].Records[0].DateStatus -eq 'RawOnly') 'localized date preserved without guessing'
Assert-True ($null -eq $fixture.Sources[1].Records[0].DateIso) 'localized date not interpreted'
Assert-True ($fixture.Sources[1].Records[1].DateIso -eq '2026-02-01') 'typed date normalized'
Assert-True ($fixture.Sources[1].Records[0].KB[0] -eq 'KB5000001') 'KB parsed'
Assert-True ($fixture.Sources[2].Records[0].State -eq 'Superseded') 'DISM state preserved'
Assert-True ($fixture.Sources[3].Records[0].State -eq 'HistoricalEvent') 'history not installed assertion'
Assert-True ($fixture.Sources[3].Records[0].Operation -eq 2) 'uninstallation history retained'
Assert-True ($fixture.Sources[3].Status -eq 'Partial') 'bounded history partial'
$failed = & $module { Invoke-UpdateAuditSource -Name QFE -Read { throw 'secret test detail' } }
$empty = & $module { Invoke-UpdateAuditSource -Name QFE -Read { @() } }
$notRequested = & $module { New-UpdateAuditSource -Name DISM -Status NotRequested }
Assert-True ($failed.Status -eq 'Error' -and $null -eq $failed.RecordCount) 'error not zero'
Assert-True ($failed.Reason -eq 'ReadFailed') 'error sanitized'
Assert-True ($empty.Status -eq 'Observed' -and $empty.RecordCount -eq 0) 'observed empty'
Assert-True ($notRequested.Status -eq 'NotRequested' -and $null -eq $notRequested.RecordCount) 'not requested not zero'
$other = [pscustomobject]@{SchemaVersion=1;ComputerName='test02.example.test';StartedUtc=$fixture.StartedUtc;CompletedUtc=$fixture.CompletedUtc;ComplianceStatus='NotAssessed';Sources=@($failed,$notRequested)}
$temp = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($temp)
try {
    $json = Join-Path $temp 'report.json'; $csv = Join-Path $temp 'report.csv'; $sim = Join-Path $temp 'simulated.json'
    @($fixture,$other) | Export-SqlManiakWindowsUpdateReport -Format JSON -Path $json | Out-Null
    @($fixture,$other) | Export-SqlManiakWindowsUpdateReport -Format CSV -Path $csv | Out-Null
    $decoded = @(Get-Content -LiteralPath $json -Raw | ConvertFrom-Json)
    Assert-True ($decoded.Count -eq 2) 'two snapshots JSON'
    Assert-True ($decoded[1].Sources[0].Status -eq 'Error') 'JSON retains failure'
    $rows = @(Import-Csv -LiteralPath $csv)
    Assert-True (@($rows | Where-Object RowType -eq 'SourceSummary').Count -eq 6) 'CSV summaries'
    Assert-True (@($rows | Where-Object { $_.Id -eq 'KB5000001' -and $_.Description -eq "'=Untrusted formula" }).Count -eq 1) 'CSV formula mitigation'
    Assert-True (@($rows | Where-Object { $_.ComputerName -eq 'test02.example.test' -and $_.Status -eq 'Error' }).Count -eq 1) 'CSV failure row'
    $fixture | Export-SqlManiakWindowsUpdateReport -Format JSON -Path $sim -WhatIf | Out-Null
    Assert-True (-not (Test-Path -LiteralPath $sim)) 'WhatIf no write'
    $before = (Get-FileHash -LiteralPath $json).Hash
    $refused = $false
    try { $fixture | Export-SqlManiakWindowsUpdateReport -Format JSON -Path $json | Out-Null } catch { $refused = $true }
    Assert-True ($refused -and (Get-FileHash -LiteralPath $json).Hash -eq $before) 'no overwrite'
} finally { Remove-Item -LiteralPath $temp -Recurse -Force }
'WU-01: PASS (offline projection, uncertainty, source boundaries, JSON/CSV, WhatIf, no overwrite)'
