#Requires -Version 5.1
[CmdletBinding()]
param([string]$MatrixPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $MatrixPath) { $MatrixPath = Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
Import-Module (Join-Path $PSScriptRoot 'Private/ProbeEvidence.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/CommandDiscovery.psm1') -Force
$m = Get-Content -LiteralPath $MatrixPath -Raw | ConvertFrom-Json
$hash = (Get-FileHash -LiteralPath $MatrixPath -Algorithm SHA256).Hash
$p = Get-Content -LiteralPath (Join-Path $root 'docs/compatibility/probe-evidence-schema.json') -Raw | ConvertFrom-Json
$temp = Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-'+[guid]::NewGuid())
$oldPath = $env:PSModulePath
try {
    $null = New-Item -ItemType Directory -Path $temp -Force
    $path = Join-Path $temp 'report.json'
    & (Join-Path $PSScriptRoot 'Invoke-CompatibilityProbe.ps1') -MatrixPath $MatrixPath -OutputPath $path
    $json = [IO.File]::ReadAllText($path)
    $report = if ($PSVersionTable.PSVersion -ge [version]'7.5') { $json | ConvertFrom-Json -DateKind String } else { $json | ConvertFrom-Json }
    if ($report.records.Count -ne 188 -or $report.evidenceKind -cne 'OBSERVED' -or -not (Assert-ProbeEvidence -Report $report -Matrix $m -MatrixSha256 $hash -Contract $p)) { throw 'Observed report validation failed' }
    $bytes = [IO.File]::ReadAllBytes($path)
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191) { throw 'Unexpected UTF-8 BOM' }
    if (@($report.records | Where-Object { $_.key -eq 'get-command' -and $_.discovery -in @('FOUND_LOADED','AMBIGUOUS') }).Count -ne 1) { throw 'Core command not discovered' }
    if (@($report.records | Where-Object { $_.key -eq '.\helloworld.ps1' -and $_.discovery -eq 'SKIPPED' }).Count -ne 1) { throw 'Script skip failed' }
    # Disposable module would throw if autoloaded. No candidate is executed.
    $sentinel = 'SQLManiakProbeSentinel'+[guid]::NewGuid().ToString('N')
    $moduleDir = Join-Path $temp $sentinel
    $null = New-Item -ItemType Directory -Path $moduleDir -Force
    $command = 'Get-'+$sentinel
    $marker = Join-Path $temp 'imported.txt'
    $body = '[IO.File]::WriteAllText('''+$marker.Replace("'","''")+''',''imported''); throw ''Unexpected import''; function '+$command+' { throw ''Unexpected execution'' }; Export-ModuleMember -Function '+$command
    [IO.File]::WriteAllText((Join-Path $moduleDir ($sentinel+'.psm1')),$body)
    $env:PSModulePath = $temp+[IO.Path]::PathSeparator+$oldPath
    $row = [pscustomobject]@{key=$command.ToLowerInvariant();effectiveName=$command;classification='COMMAND_CANDIDATE'}
    $result = @(Get-ProbeDiscoveryRecords -Rows @($row))
    if ($result.Count -ne 1 -or $result[0].discovery -cne 'NOT_FOUND_IN_SCOPE' -or (Test-Path -LiteralPath $marker) -or @(Get-Module -Name $sentinel).Count -ne 0) { throw 'Autoload guard failed' }
    Write-Host 'Autoload sentinel PASS'
    if ((Get-FileHash -LiteralPath $MatrixPath -Algorithm SHA256).Hash -cne $hash) { throw 'Matrix modified' }
    Write-Host "PHASE 01C.3b PASS - $($report.profileId), 188 observed discovery records, contract, UTF-8 and autoload guard; execution NOT_TESTED."
} finally {
    $env:PSModulePath = $oldPath
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
