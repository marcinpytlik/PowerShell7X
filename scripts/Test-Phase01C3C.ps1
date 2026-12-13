#Requires -Version 5.1
[CmdletBinding()]
param([string]$MatrixPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $MatrixPath) { $MatrixPath = Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
Import-Module (Join-Path $PSScriptRoot 'Private/ProbeEvidence.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/ModuleInventory.psm1') -Force
$m = Get-Content -LiteralPath $MatrixPath -Raw | ConvertFrom-Json
$hash = (Get-FileHash -LiteralPath $MatrixPath).Hash
$p = Get-Content -LiteralPath (Join-Path $root 'docs/compatibility/probe-evidence-schema.json') -Raw | ConvertFrom-Json
$temp = Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-'+[guid]::NewGuid())
$oldPath = $env:PSModulePath
try {
    $null = New-Item -ItemType Directory -Path $temp -Force
    $sentinel = 'SQLManiakMetadata'+[guid]::NewGuid().ToString('N')
    $command = 'Get-'+$sentinel
    $dir = Join-Path $temp $sentinel
    $null = New-Item -ItemType Directory -Path $dir -Force
    $marker = Join-Path $temp 'imported.txt'
    $body = '[IO.File]::WriteAllText('''+$marker.Replace("'","''")+''',''imported''); throw ''Unexpected import''; function '+$command+' { throw ''Unexpected execution'' }; Export-ModuleMember -Function '+$command
    [IO.File]::WriteAllText((Join-Path $dir ($sentinel+'.psm1')),$body)
    $manifest = "@{ RootModule = '$sentinel.psm1'; ModuleVersion = '1.0.0'; FunctionsToExport = @('$command'); CmdletsToExport = @(); AliasesToExport = @(); VariablesToExport = @() }"
    [IO.File]::WriteAllText((Join-Path $dir ($sentinel+'.psd1')),$manifest)
    $env:PSModulePath = $temp+[IO.Path]::PathSeparator+$oldPath
    $modules = @(Get-ProbeModuleInventory)
    $found = @($modules | Where-Object name -EQ $sentinel)
    if ($found.Count -ne 1 -or $found[0].loaded -or $found[0].version -ne '1.0.0' -or (Test-Path -LiteralPath $marker)) { throw 'Metadata sentinel failed' }
    $row = [pscustomobject]@{key=$command.ToLowerInvariant();effectiveName=$command;discovery='NOT_FOUND_IN_SCOPE';execution='NOT_TESTED';matches=@();reason='Fixture'}
    $enriched = @(Add-ProbeModuleEvidence -Records @($row) -Modules $modules)
    if ($enriched.Count -ne 1 -or $enriched[0].discovery -ne 'FOUND_AVAILABLE_METADATA' -or $enriched[0].matches[0].moduleLoaded -or (Test-Path -LiteralPath $marker)) { throw 'Metadata enrichment failed' }
    Write-Host 'Metadata sentinel PASS - export discovered without import'
    $row.discovery='NOT_FOUND_IN_SCOPE'; $row.matches=@()
    $duplicate = [pscustomobject]@{name=$sentinel;version='2.0.0';loaded=$false;exports=$found[0].exports}
    $multi = @(Add-ProbeModuleEvidence -Records @($row) -Modules @($found[0],$duplicate))
    if ($multi[0].discovery -ne 'AMBIGUOUS' -or $multi[0].matches.Count -ne 2) { throw 'Multiple version fixture failed' }
    Write-Host 'Multiple version fixture PASS'
    $row.discovery='SKIPPED'; $row.matches=@()
    $skip = @(Add-ProbeModuleEvidence -Records @($row) -Modules $modules)
    if ($skip[0].discovery -ne 'SKIPPED' -or $skip[0].matches.Count -ne 0) { throw 'Skip preservation failed' }
    $path = Join-Path $temp 'report.json'
    & (Join-Path $PSScriptRoot 'Invoke-CompatibilityProbe.ps1') -MatrixPath $MatrixPath -OutputPath $path -IncludeModuleMetadata
    $json = [IO.File]::ReadAllText($path)
    $report = if ($PSVersionTable.PSVersion -ge [version]'7.5') { $json | ConvertFrom-Json -DateKind String } else { $json | ConvertFrom-Json }
    if ($report.records.Count -ne 188 -or $report.moduleInventory.Count -lt 1 -or $report.moduleDiscoveryScope -cne 'LIST_AVAILABLE_EXPORT_METADATA' -or -not (Assert-ProbeEvidence -Report $report -Matrix $m -MatrixSha256 $hash -Contract $p)) { throw 'Enriched contract failed' }
    if ((Test-Path -LiteralPath $marker) -or @(Get-Module -Name $sentinel).Count -ne 0 -or (Get-FileHash -LiteralPath $MatrixPath).Hash -cne $hash) { throw 'Safety or integrity failure' }
    Write-Host "PHASE 01C.3c PASS - $($report.profileId), 188 records, $($report.moduleInventory.Count) module entries, metadata sentinel and multiple versions; execution NOT_TESTED."
} finally {
    $env:PSModulePath = $oldPath
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
