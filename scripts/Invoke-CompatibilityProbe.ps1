#Requires -Version 5.1
[CmdletBinding()]
param([string]$MatrixPath,[string]$OutputPath,[switch]$IncludeModuleMetadata,[switch]$IncludeResolution)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
# Bootstrap only trusted inbox modules, before the discovery guard.
foreach ($moduleName in @('Microsoft.PowerShell.Management','Microsoft.PowerShell.Utility')) {
    $manifest = Join-Path $PSHOME ('Modules/'+$moduleName+'/'+$moduleName+'.psd1')
    Import-Module -Name $manifest -ErrorAction Stop
}
Import-Module (Join-Path $PSScriptRoot 'Private/ProbeEvidence.psm1') -Force -ErrorAction Stop
Import-Module (Join-Path $PSScriptRoot 'Private/CommandDiscovery.psm1') -Force -ErrorAction Stop
if ($IncludeModuleMetadata) { Import-Module (Join-Path $PSScriptRoot 'Private/ModuleInventory.psm1') -Force -ErrorAction Stop }
if ($IncludeResolution) { Import-Module (Join-Path $PSScriptRoot 'Private/CommandResolution.psm1') -Force -ErrorAction Stop }
$PSModuleAutoLoadingPreference = 'None'
if (-not $MatrixPath) { $MatrixPath = Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
$MatrixPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($MatrixPath)
$m = Get-Content -LiteralPath $MatrixPath -Raw | ConvertFrom-Json
$hash = (Get-FileHash -LiteralPath $MatrixPath -Algorithm SHA256).Hash
$p = Get-Content -LiteralPath (Join-Path $root 'docs/compatibility/probe-evidence-schema.json') -Raw | ConvertFrom-Json
$baseline = Get-Content -LiteralPath (Join-Path $root 'docs/audit/upstream-inventory.json') -Raw | ConvertFrom-Json
if ($m.schemaVersion -ne 1 -or $m.upstreamCommit -cne $baseline.upstream.commit) { throw 'Invalid matrix baseline' }
$version = $PSVersionTable.PSVersion
$edition = $PSVersionTable.PSEdition
$os = if ($edition -eq 'Desktop') {'Windows'} elseif ($IsWindows) {'Windows'} elseif ($IsLinux) {'Linux'} else {'Other'}
$prefix = $version.Major.ToString()+'.'+$version.Minor.ToString()
$profiles = @($p.profiles | Where-Object { $_.edition -ceq $edition -and $_.os -ceq $os -and $_.versionPrefix -ceq $prefix })
if ($profiles.Count -ne 1) { throw 'Host does not match a supported probe profile' }
$profile = $profiles[0]
if (-not $OutputPath) {
    $folder = if ($IncludeResolution) {'phase-01c3d'} elseif ($IncludeModuleMetadata) {'phase-01c3c'} else {'phase-01c3b'}
    $OutputPath = Join-Path $root ('artifacts/'+$folder+'/'+$profile.id+'.json')
}
$OutputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath)
if ($OutputPath -ieq $MatrixPath) { throw 'Refusing to overwrite matrix' }
$rows = @($m.matrix | Where-Object platform -CEQ $profile.id)
$architecture = if ($edition -eq 'Desktop') { if ([Environment]::Is64BitProcess) {'64-bit'} else {'32-bit'} } else { [System.Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString() }
$hostData = [pscustomobject]@{psVersion=$version.ToString();psEdition=$edition;os=$os;osVersion=[Environment]::OSVersion.VersionString;architecture=$architecture;moduleAutoLoading='None';scope='LOCAL_DISCOVERY_ONLY'}
$records = @(Get-ProbeDiscoveryRecords -Rows $rows)
$modules = @()
if ($IncludeModuleMetadata) {
    $modules = @(Get-ProbeModuleInventory)
    $records = @(Add-ProbeModuleEvidence -Records $records -Modules $modules)
}
$report = [pscustomobject]@{schemaVersion=1;mode='DISCOVERY_ONLY';evidenceKind='OBSERVED';runId=[guid]::NewGuid().ToString();capturedUtc=[DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ss.fffZ',[Globalization.CultureInfo]::InvariantCulture);upstreamCommit=$m.upstreamCommit;matrixSha256=$hash;profileId=$profile.id;host=$hostData;records=$records}
if ($IncludeModuleMetadata) {
    $report | Add-Member -NotePropertyName moduleInventory -NotePropertyValue $modules
    $report | Add-Member -NotePropertyName moduleDiscoveryScope -NotePropertyValue 'LIST_AVAILABLE_EXPORT_METADATA'
}
if ($IncludeResolution) {
    $resolution = @(Get-ProbeResolution -Rows $rows -Records $records)
    $report | Add-Member -NotePropertyName resolutionSchemaVersion -NotePropertyValue 1
    $report | Add-Member -NotePropertyName resolution -NotePropertyValue $resolution
    $null = Assert-ProbeResolution -Report $report
}
$null = Assert-ProbeEvidence -Report $report -Matrix $m -MatrixSha256 $hash -Contract $p
$null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($OutputPath))
[IO.File]::WriteAllText($OutputPath,($report | ConvertTo-Json -Depth 12),[Text.UTF8Encoding]::new($false))
Write-Host "DISCOVERY - $($profile.id), $($records.Count) records; execution NOT_TESTED."
Write-Host "Report: $OutputPath"
