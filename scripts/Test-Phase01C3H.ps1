#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][string]$WinPS51PackagePath,[Parameter(Mandatory)][string]$PS76WindowsPackagePath,[Parameter(Mandatory)][string]$PS76LinuxPackagePath)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/EvidencePackage.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/EvidenceReconciliation.psm1') -Force
$policy=Read-EvidenceJson (Join-Path $root 'docs/compatibility/reconciliation-rules.json')
$rules=New-ReconciliationRuleIndex $policy
if ($rules.Count -ne 54) { throw 'Rule coverage mismatch' }
$static=[pscustomobject]@{key='fixture';canonicalName='Get-Fixture';effectiveName='Get-Fixture';expectedAvailability='UNKNOWN';securityFlags=@()}
$observed=[pscustomobject]@{key='fixture';effectiveName='Get-Fixture';discovery='FOUND_LOADED';execution='NOT_TESTED'}
$resolution=[pscustomobject]@{key='fixture';originalName='Get-Fixture';effectiveName='Get-Fixture';collision='NONE';aliasComparison='NOT_APPLICABLE';precedence='NOT_EVALUATED';execution='NOT_TESTED'}
$d=Get-ReconciliationDecision $static $observed $resolution $rules
if ($d.classification -cne 'UNKNOWN_WITH_EVIDENCE' -or $static.expectedAvailability -cne 'UNKNOWN' -or $d.flags -cnotcontains 'STATIC_UNKNOWN_RETAINED') { throw 'Unknown fixture failed' }
$static.expectedAvailability='REMOVED'
if ((Get-ReconciliationDecision $static $observed $resolution $rules).classification -cne 'CONTRADICTION_REVIEW') { throw 'Contradiction fixture failed' }
$static.expectedAvailability='UNSUPPORTED'
if ((Get-ReconciliationDecision $static $observed $resolution $rules).classification -cne 'PLATFORM_SEMANTICS_REVIEW') { throw 'Platform semantics fixture failed' }
$resolution.collision='MULTIPLE_MODULE_VERSIONS'
if ((Get-ReconciliationDecision $static $observed $resolution $rules).classification -cne 'AMBIGUOUS_EVIDENCE') { throw 'Collision fixture failed' }
$resolution.collision='NONE'
$observed.execution='PASS'
$rejected=$false
try { $null=Get-ReconciliationDecision $static $observed $resolution $rules } catch { if ($_.Exception.Message -ceq 'Reconciliation identity or execution mismatch') {$rejected=$true} else {throw} }
if (-not $rejected) { throw 'Fabricated execution accepted' }
Write-Host '54 rules and reconciliation fixtures PASS'
$temp=Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-'+[guid]::NewGuid())
$null=New-Item -ItemType Directory -Path $temp
$argsMap=@{WinPS51PackagePath=$WinPS51PackagePath;PS76WindowsPackagePath=$PS76WindowsPackagePath;PS76LinuxPackagePath=$PS76LinuxPackagePath;OutputRoot=$temp}
try {
    & (Join-Path $PSScriptRoot 'New-ReconciledCompatibilityMatrix.ps1') @argsMap
    & (Join-Path $PSScriptRoot 'New-ReconciledCompatibilityMatrix.ps1') @argsMap
    $dirs=@(Get-ChildItem -LiteralPath $temp -Directory)
    if ($dirs.Count -ne 2) { throw 'Expected two outputs' }
    foreach ($name in @('reconciled-matrix.json','reconciled-matrix.csv','reconciliation-summary.csv')) {
        if ((Get-FileHash -LiteralPath (Join-Path $dirs[0].FullName $name)).Hash -cne (Get-FileHash -LiteralPath (Join-Path $dirs[1].FullName $name)).Hash) { throw "Non-deterministic output: $name" }
    }
    Write-Host 'Deterministic JSON and CSV PASS'
    $result=Read-EvidenceJson (Join-Path $dirs[0].FullName 'reconciled-matrix.json')
    $staticMatrix=Read-EvidenceJson (Join-Path $WinPS51PackagePath 'matrix.json')
    if ($result.matrix.Count -ne 564 -or $result.sourceCatalog.Count -ne 229 -or $result.contextReview.Count -ne 41 -or $result.provenance.Count -ne 3) { throw 'Output coverage mismatch' }
    $index=@{}; foreach ($row in $staticMatrix.matrix) { $index.Add(($row.platform+'|'+$row.key),$row) }
    $seen=@{}
    foreach ($row in $result.matrix) {
        $key=$row.platform+'|'+$row.key
        if ($seen.ContainsKey($key) -or -not $index.ContainsKey($key) -or ($row.static | ConvertTo-Json -Depth 20 -Compress) -cne ($index[$key] | ConvertTo-Json -Depth 20 -Compress) -or $row.expectedAvailability -cne $index[$key].expectedAvailability -or $row.execution -cne 'NOT_TESTED' -or $row.precedence -cne 'NOT_EVALUATED') { throw 'Static hypothesis or identity changed' }
        $seen.Add($key,$true)
    }
    if (@($result.matrix | Where-Object expectedAvailability -CEQ 'UNKNOWN').Count -ne 369) { throw 'Unknown coverage mismatch' }
    Write-Host 'Static hypotheses, 369 UNKNOWN and source coverage PASS'
    $argsMap.PS76LinuxPackagePath=$PS76WindowsPackagePath
    $rejected=$false
    try { & (Join-Path $PSScriptRoot 'New-ReconciledCompatibilityMatrix.ps1') @argsMap } catch { if ($_.Exception.Message -ceq 'Invalid package manifest') {$rejected=$true} else {throw} }
    if (-not $rejected) { throw 'Wrong profile accepted' }
    Write-Host 'Wrong profile rejection PASS'
} finally { Remove-Item -LiteralPath $temp -Recurse -Force }
Write-Host 'PHASE 01C.3h PASS - 564 reconciled cells, original hypotheses preserved, deterministic outputs; execution NOT_TESTED.'
