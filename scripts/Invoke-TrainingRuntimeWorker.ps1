#Requires -Version 5.1
[CmdletBinding()]
param([Parameter(Mandatory)][ValidatePattern('^RT(?:0[1-9]|1[0-9]|2[0-4])$')][string]$ScenarioId,[Parameter(Mandatory)][ValidateSet('WINPS51','PS76_WINDOWS','PS76_LINUX')][string]$ExpectedProfile)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$v=$PSVersionTable.PSVersion
$edition=$PSVersionTable.PSEdition
$os=if ([Environment]::OSVersion.Platform -eq [PlatformID]::Win32NT) {'Windows'} elseif (Test-Path -LiteralPath '/proc/sys/kernel/ostype') {'Linux'} else {'Other'}
$actualProfile=if ($edition -eq 'Desktop' -and $v.Major -eq 5 -and $v.Minor -eq 1 -and $os -eq 'Windows') {'WINPS51'} elseif ($edition -eq 'Core' -and $v.Major -eq 7 -and $v.Minor -eq 6 -and $os -eq 'Windows') {'PS76_WINDOWS'} elseif ($edition -eq 'Core' -and $v.Major -eq 7 -and $v.Minor -eq 6 -and $os -eq 'Linux') {'PS76_LINUX'} else {'UNSUPPORTED'}
if ($actualProfile -cne $ExpectedProfile -or -not [Environment]::Is64BitProcess) { throw 'Worker engine identity mismatch' }
$root=Split-Path -Parent $PSScriptRoot
$plan=Get-Content -LiteralPath (Join-Path $root 'docs/compatibility/training-runtime-scenarios.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$bindings=Get-Content -LiteralPath (Join-Path $root 'docs/compatibility/local-runtime-bindings.json') -Raw -Encoding UTF8 | ConvertFrom-Json
# Explicitly restrict the worker to the 18 reviewed IDs; no user-supplied script or path.
$allowed=@('RT01','RT02','RT03','RT04','RT05','RT06','RT07','RT08','RT09','RT10','RT11','RT12','RT13','RT14','RT15','RT16','RT18','RT24')
if ($ScenarioId -cnotin $allowed) { throw 'Scenario is not a reviewed local fixture' }
$s=@($plan.scenarios | Where-Object id -CEQ $ScenarioId)
$b=@($bindings.bindings | Where-Object id -CEQ $ScenarioId)
if ($s.Count -ne 1 -or $b.Count -ne 1 -or $s[0].route -cne 'LOCAL' -or $s[0].approval -cne 'DENIED' -or $s[0].network -cne 'DENIED' -or $s[0].execution -cne 'NOT_TESTED' -or $b[0].assertionId -cne $s[0].assertionId) { throw 'Invalid reviewed binding' }
if ($b[0].path -cnotmatch ('^demos/Runtime/'+$ScenarioId+'-[A-Za-z]+\.ps1$')) { throw 'Invalid demo path' }
$demo=Join-Path $root $b[0].path
$fixture=Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-RT-'+[guid]::NewGuid().ToString())
$null=New-Item -ItemType Directory -Path $fixture
$ok=$false
try {
    $values=@(& $demo -FixtureRoot $fixture)
    if ($values.Count -ne 1 -or $values[0] -isnot [bool]) { throw 'Invalid demo assertion output' }
    $ok=$values[0]
} finally {
    Remove-Item -LiteralPath $fixture -Recurse -Force
}
if (Test-Path -LiteralPath $fixture) { throw 'Fixture cleanup failed' }
if (-not $ok) { throw 'Fixture assertion failed' }
# Emit only a bounded protocol token, not environment information.
Write-Output ('TRAINING_PASS|'+$ScenarioId+'|'+$s[0].assertionId+'|'+$actualProfile+'|'+$v.ToString()+'|'+$edition+'|'+$os+'|64')
