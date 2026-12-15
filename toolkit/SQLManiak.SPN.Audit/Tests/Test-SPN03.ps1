#Requires -Version 7.6
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
& (Join-Path $PSScriptRoot 'Test-SPN02.ps1')

Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'SQLManiak.SPN.Audit.psd1') -Force

function Assert-Condition {
    param([bool] $Condition, [string] $Label)
    if (-not $Condition) { throw "SPN-03 failed: $Label" }
}

# Default calls must be inert even on a domain-joined Windows computer.
$dns = Resolve-SqlManiakSpnHost -HostName 'pbirs.example.test'
$ad = Get-SqlManiakSpnComputer -HostName 'pbirs.example.test'
$tcp = Test-SqlManiakSpnEndpoint -HostName 'sql-fci.example.test' -IPAddress '192.0.2.30' -Port 1520
foreach ($item in @($dns,$ad,$tcp)) {
    Assert-Condition ($item.Status -eq 'NotRequested') 'live opt-in required'
    Assert-Condition ($item.SchemaVersion -eq 3) 'observation schema'
    Assert-Condition (-not [string]::IsNullOrWhiteSpace($item.ObservedUtc)) 'timestamp'
}
$short = Resolve-SqlManiakSpnHost -HostName 'PBIRS' -Live
Assert-Condition ($short.Reason -eq 'ShortNameRequiresExplicitFqdn') 'do not expand short name'
$invalidIpRejected = $false
try {
    Test-SqlManiakSpnEndpoint -HostName 'pbirs.example.test' -IPAddress 'pbirs.example.test' -Port 443 | Out-Null
}
catch { $invalidIpRejected = $true }
Assert-Condition $invalidIpRejected 'reject DNS name for literal IP'
$invalidPortRejected = $false
try {
    Test-SqlManiakSpnEndpoint -HostName 'pbirs.example.test' -IPAddress '192.0.2.20' -Port 0 | Out-Null
}
catch { $invalidPortRejected = $true }
Assert-Condition $invalidPortRejected 'reject invalid port'

$records = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Fixtures/inventory-cases.json') -Raw | ConvertFrom-Json
$inventory = @($records | Get-SqlManiakSpnInventory)
$observations = @(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Fixtures/evidence-cases.json') -Raw | ConvertFrom-Json)
$report = @($inventory | Get-SqlManiakSpnEvidence -Observation $observations)
Assert-Condition ($report.Count -eq 7) 'one row per raw SPN, including repeated values'
Assert-Condition ($report[0].EvidenceCount -eq 2) 'match host ordinal-ignore-case; no HTTP port inference; no alias inference'
Assert-Condition ($report[0].Observations[1].Status -eq 'NotObserved') 'AD negative observation stays distinct'
Assert-Condition ($report[0].Observations[0].Details.Aliases[0].Target -eq 'node.example.test') 'retain alias evidence'
Assert-Condition ($report[1].EvidenceCount -eq 2) 'CMDB and DNS error retained'
Assert-Condition ($report[1].Decision -eq 'INVESTIGATE') 'negative observation not removal decision'
Assert-Condition ($report[3].EvidenceCount -eq 2) 'different raw case correlates'
Assert-Condition ($report[4].EvidenceCount -eq 1) 'only exact TCP port'
Assert-Condition ($report[4].Observations[0].Details.Port -eq 1520) 'explicit TCP port'
Assert-Condition ($report[6].CorrelationStatus -eq 'UnsupportedSpn') 'unsupported SPN retained'
Assert-Condition ($report[6].EvidenceCount -eq 0) 'unsupported SPN not probed'
Assert-Condition (@($report | Where-Object Decision -ne 'INVESTIGATE').Count -eq 0) 'no automated removal'

$empty = @($inventory | Get-SqlManiakSpnEvidence)
Assert-Condition ($empty[0].CorrelationStatus -eq 'NoMatchingObservations') 'absence of evidence remains unknown'
Assert-Condition ($empty[0].EvidenceCount -eq 0) 'no default live query'

Write-Output 'SPN-03: PASS (inert defaults, strict endpoint, synthetic DNS/AD/TCP/CMDB evidence, exact correlation)'
