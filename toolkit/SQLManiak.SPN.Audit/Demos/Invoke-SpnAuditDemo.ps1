#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][string] $OutputDirectory)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not [System.IO.Path]::IsPathFullyQualified($OutputDirectory) -or $OutputDirectory -match '\A[\\/]{2}') {
    throw 'Specify an existing absolute local directory.'
}
$dir = Get-Item -LiteralPath $OutputDirectory -ErrorAction Stop
if ($dir -isnot [System.IO.DirectoryInfo]) { throw 'OutputDirectory must be a filesystem directory.' }
if (@(Get-ChildItem -LiteralPath $dir.FullName -Force).Count -ne 0) { throw 'Use an empty dedicated directory.' }

Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'SQLManiak.SPN.Audit.psd1') -Force
$scenario = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Fixtures/pbirs-scenario.json') -Raw | ConvertFrom-Json -DateKind String
$asOf = [datetimeoffset] '2026-01-20T12:00:00Z' # Synthetic reference date only.
$inventory = @($scenario.Inventory | Get-SqlManiakSpnInventory)
$delegation = @($inventory | Get-SqlManiakDelegationState)
$duplicates = $inventory | Get-SqlManiakSpnDuplicate
$evidence = @($inventory | Get-SqlManiakSpnEvidence -Observation $scenario.Observations)
$classification = @($evidence | Get-SqlManiakSpnClassification -Review $scenario.Reviews -DuplicateSummary $duplicates -AsOfUtc $asOf)

$artifacts = @(
    $classification | Export-SqlManiakSpnReport -Format HTML -Path (Join-Path $dir.FullName 'training-report.html')
    $classification | Export-SqlManiakSpnReport -Format CSV -Path (Join-Path $dir.FullName 'training-report.csv')
    $classification | Export-SqlManiakSpnReport -Format JSON -Path (Join-Path $dir.FullName 'training-report.json')
    $inventory | Export-SqlManiakSpnSnapshot -Path (Join-Path $dir.FullName 'training-before.json')
)
$packet = $classification | New-SqlManiakSpnChangeRequest -AsOfUtc $asOf -Path (Join-Path $dir.FullName 'training-review-packet.json')
$artifacts += $packet.Artifact

# SIMULATION: modify only the synthetic in-memory input. No directory write.
$scenario.Inventory[0].servicePrincipalName = @($scenario.Inventory[0].servicePrincipalName | Where-Object { $_ -cne 'HTTP/retired.example.test' })
$simulated = @($scenario.Inventory | Get-SqlManiakSpnInventory)
$artifacts += $simulated | Export-SqlManiakSpnSnapshot -Path (Join-Path $dir.FullName 'training-simulated-after.json')
$before = Get-Content -LiteralPath (Join-Path $dir.FullName 'training-before.json') -Raw | ConvertFrom-Json -DateKind String
$after = Get-Content -LiteralPath (Join-Path $dir.FullName 'training-simulated-after.json') -Raw | ConvertFrom-Json -DateKind String
$delta = Compare-SqlManiakSpnSnapshot -Before $before -After $after

[pscustomobject]@{
    Scenario = 'SyntheticTrainingOnly'
    EvaluationUtc = $asOf.ToString('o')
    InventoryCount = $inventory.Count
    Delegation = $delegation
    DuplicateSummary = $duplicates
    Classification = $classification
    Packet = $packet
    SimulatedDelta = $delta
    Artifacts = $artifacts
    AdModificationAuthorized = $false
}
