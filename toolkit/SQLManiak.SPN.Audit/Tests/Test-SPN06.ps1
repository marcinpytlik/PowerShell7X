#Requires -Version 7.6
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path $PSScriptRoot -Parent
# Dependencies are explicitly provisioned by the operator. No downloads here.
Import-Module Pester -RequiredVersion 5.7.1 -ErrorAction Stop
Import-Module PSScriptAnalyzer -RequiredVersion 1.24.0 -ErrorAction Stop
& (Join-Path $PSScriptRoot 'Test-SPN05.ps1')

# Source syntax and conservative command allowlist. This is a regression
# guard, not a proof about arbitrary .NET calls, providers, or runtime code.
$sources = @(
    Get-Item -LiteralPath (Join-Path $root 'SQLManiak.SPN.Audit.psm1')
    Get-Item -LiteralPath (Join-Path $root 'SQLManiak.SPN.Audit.psd1')
    Get-ChildItem -LiteralPath (Join-Path $root 'Public') -Filter '*.ps1' -File
    Get-ChildItem -LiteralPath (Join-Path $root 'Private') -Filter '*.ps1' -File
)
$trees = @(
    foreach ($source in $sources) {
        $tokens = $null
        $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($source.FullName, [ref] $tokens, [ref] $errors)
        if ($errors.Count -ne 0) { throw "Parse errors in $($source.Name)" }
        [pscustomobject]@{ Name = $source.Name; Ast = $ast }
    }
)
$allowed = @(
    'Set-StrictMode','Join-Path','Import-Module','Export-ModuleMember',
    'Where-Object','ForEach-Object','Sort-Object','ConvertTo-Json','ConvertTo-Csv',
    'Get-FileHash','Add-Member','ActiveDirectory\Get-ADObject','DnsClient\Resolve-DnsName'
)
foreach ($tree in $trees) {
    $allowed += @($tree.Ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true) | ForEach-Object Name)
}
foreach ($tree in $trees) {
    foreach ($command in $tree.Ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.CommandAst] }, $true)) {
        $name = $command.GetCommandName()
        if ($command.InvocationOperator -eq 'Dot' -and $tree.Name -eq 'SQLManiak.SPN.Audit.psm1' -and
            $command.Extent.Text -cmatch '\A\. \(Join-Path \$PSScriptRoot ''(Public|Private)/[A-Za-z0-9-]+\.ps1''\)\z') { continue }
        if ($command.InvocationOperator -in @('Dot','Ampersand') -or $name -notin $allowed) {
            throw "Command outside reviewed allowlist in $($tree.Name): $name"
        }
    }
}
Write-Output "SPN-06 AST: PASS ($($sources.Count) module source files)"

$config = New-PesterConfiguration
$config.Run.Path = Join-Path $PSScriptRoot 'Security.Tests.ps1'
$config.Run.PassThru = $true
$config.Output.Verbosity = 'Detailed'
$result = Invoke-Pester -Configuration $config
if ($result.Result -ne 'Passed' -or $result.FailedCount -ne 0 -or $result.PassedCount -lt 12) {
    throw 'Pester gate failed or did not execute the expected tests.'
}
Write-Output "SPN-06 Pester: PASS ($($result.PassedCount) passed, $($result.SkippedCount) skipped)"

# All diagnostics remain visible. Error/ParseError and selected security
# warnings fail the gate; other warnings are review items, not silently waived.
$diagnostics = @(Invoke-ScriptAnalyzer -Path $root -Recurse -ErrorAction Stop)
if ($diagnostics.Count -gt 0) {
    $diagnostics | Select-Object RuleName, Severity, ScriptName, Line | Format-Table -AutoSize | Out-Host
}
$securityRules = @('PSAvoidUsingInvokeExpression','PSAvoidUsingPlainTextForPassword',
    'PSAvoidUsingConvertToSecureStringWithPlainText','PSAvoidUsingUsernameAndPasswordParams')
$blocking = @($diagnostics | Where-Object { $_.Severity -in @('Error','ParseError') -or $_.RuleName -in $securityRules })
if ($blocking.Count -gt 0) { throw "PSScriptAnalyzer has $($blocking.Count) blocking diagnostics." }
Write-Output "SPN-06 PSScriptAnalyzer: PASS ($($diagnostics.Count) nonblocking diagnostics for review)"
Write-Output 'SPN-06: PASS (offline regression, AST, Pester, analyzer policy; live integration NOT RUN)'
