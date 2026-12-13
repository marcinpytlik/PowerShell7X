#Requires -Version 7.0
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$required = @(
    'README.md', 'ROADMAP.md', 'CHANGELOG.md', 'THIRD-PARTY-NOTICES.md',
    'SECURITY.md', 'CONTRIBUTING.md', '.gitignore', '.editorconfig', '.gitattributes',
    'docs/architecture/README.md', 'docs/decisions/ADR-0001-baseline.md',
    'docs/phases/PHASE-00.md', 'docs/acceptance/PHASE-00.md',
    'docs/audit/README.md', 'docs/compatibility/README.md',
    'instructor/README.md', 'student/README.md', 'environment/README.md',
    'toolkit/SQLManiak.PowerShell/README.md', 'tests/README.md',
    'scripts/Test-Phase00.ps1', '.github/workflows/README.md'
)
$failures = [System.Collections.Generic.List[string]]::new()
foreach ($path in $required) {
    if (-not (Test-Path -LiteralPath (Join-Path $root $path) -PathType Leaf)) {
        $failures.Add("Missing: $path")
    }
}
foreach ($file in Get-ChildItem -LiteralPath $root -Recurse -File -Include *.ps1,*.psm1,*.psd1) {
    $tokens = $null
    $errors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$errors)
    foreach ($errorItem in $errors) {
        $failures.Add("Parser: $($file.FullName): $($errorItem.Message)")
    }
}
$readme = Join-Path $root 'README.md'
if (Test-Path -LiteralPath $readme -PathType Leaf) {
    foreach ($match in [regex]::Matches((Get-Content -LiteralPath $readme -Raw), '\]\(([^)]+)\)')) {
        $target = $match.Groups[1].Value
        if ($target -match '^(https?://|#|mailto:)') { continue }
        $target = ($target -split '#', 2)[0]
        if (-not (Test-Path -LiteralPath (Join-Path $root $target))) {
            $failures.Add("Broken README link: $target")
        }
    }
}
if ($failures.Count -gt 0) {
    foreach ($failure in $failures) { Write-Host "FAIL: $failure" }
    exit 1
}
Write-Host "PHASE 00 PASS — $($required.Count) required files, PowerShell syntax, README links."
exit 0
