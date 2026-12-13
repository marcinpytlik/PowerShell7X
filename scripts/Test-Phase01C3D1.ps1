#Requires -Version 5.1
[CmdletBinding()]
param([string]$MatrixPath)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
if (-not $MatrixPath) { $MatrixPath=Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
Import-Module (Join-Path $PSScriptRoot 'Private/CommandResolution.psm1') -Force
$hash=(Get-FileHash -LiteralPath $MatrixPath).Hash
$alias=Resolve-ProbeAlias -Name a -Aliases @{a='b';b=@('Get-One','Get-Two')} -Commands @{'Get-One'=$true}
if ($alias.state -cne 'AMBIGUOUS_ALIAS' -or $alias.chain.Count -ne 2) { throw 'Intermediate alias ambiguity failed' }
Write-Host 'Intermediate alias ambiguity PASS'
$m1=[pscustomobject]@{moduleName='A';moduleVersion='1.0'}
$m2=[pscustomobject]@{moduleName='A';moduleVersion='2.0'}
$m3=[pscustomobject]@{moduleName='B';moduleVersion='1.0'}
$cases=@(
    @{expected='NONE';args=@{}}
    @{expected='COMMAND_TYPE_COLLISION';args=@{Types=@('Alias','Function','Cmdlet');SessionCount=3}}
    @{expected='SESSION_MULTIPLE_MATCHES';args=@{Types=@('Function');SessionCount=2}}
    @{expected='MULTIPLE_MODULE_VERSIONS';args=@{Metadata=@($m1,$m2)}}
    @{expected='MULTIPLE_MODULES';args=@{Metadata=@($m1,$m3)}}
    @{expected='DUPLICATE_MODULE_IDENTITY';args=@{Metadata=@($m1,$m1)}}
    @{expected='APPLICATION_PATH_COLLISION';args=@{ApplicationCount=2;UniquePaths=2}}
    @{expected='APPLICATION_DUPLICATE_PATH';args=@{ApplicationCount=2;UniquePaths=1}}
)
foreach ($case in $cases) {
    $parameters=$case.args
    if ((Get-ProbeCollision @parameters) -cne $case.expected) { throw "Collision fixture failed: $($case.expected)" }
    Write-Host "Collision $($case.expected) PASS"
}
if ((Get-ProbePathIdentity -Path 'C:\Windows\Notepad.exe' -WindowsPath $true) -cne (Get-ProbePathIdentity -Path 'c:\windows\notepad.exe' -WindowsPath $true)) { throw 'Windows path case failed' }
if ((Get-ProbePathIdentity -Path '/usr/bin/App' -WindowsPath $false) -ceq (Get-ProbePathIdentity -Path '/usr/bin/app' -WindowsPath $false)) { throw 'Linux path case failed' }
Write-Host 'Windows and Linux path case fixtures PASS'
$temp=Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-'+[guid]::NewGuid())
try {
    $path=Join-Path $temp 'report.json'
    & (Join-Path $PSScriptRoot 'Invoke-CompatibilityProbe.ps1') -MatrixPath $MatrixPath -OutputPath $path -IncludeModuleMetadata -IncludeResolution
    $json=[IO.File]::ReadAllText($path)
    $report=if ($PSVersionTable.PSVersion -ge [version]'7.5') {$json | ConvertFrom-Json -DateKind String} else {$json | ConvertFrom-Json}
    if ($report.resolution.Count -ne 188 -or -not (Assert-ProbeResolution -Report $report)) { throw 'Resolution contract failed' }
    $row=@($report.resolution | Where-Object collision -EQ 'NONE')[0]
    $row.collision='MULTIPLE_MODULES'
    $rejected=$false
    try { $null=Assert-ProbeResolution -Report $report } catch { if ($_.Exception.Message -ceq 'Collision evidence mismatch') {$rejected=$true} else {throw} }
    if (-not $rejected -or (Get-FileHash -LiteralPath $MatrixPath).Hash -cne $hash) { throw 'Negative or integrity test failed' }
    Write-Host 'Fabricated collision rejection PASS'
    Write-Host "PHASE 01C.3d.1 PASS - $($report.profileId), 8 collision fixtures, intermediate alias ambiguity, path case and contract; execution NOT_TESTED."
} finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force } }
