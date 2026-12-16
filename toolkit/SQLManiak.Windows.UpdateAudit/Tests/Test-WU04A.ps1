#Requires -Version 7.4
[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$root=Split-Path $PSScriptRoot -Parent
# Explicitly provisioned dependencies; no module installation or network requests.
Import-Module Pester -RequiredVersion 5.7.1 -ErrorAction Stop
Import-Module PSScriptAnalyzer -RequiredVersion 1.24.0 -ErrorAction Stop
$sources=@(
    Get-Item -LiteralPath (Join-Path $root 'SQLManiak.Windows.UpdateAudit.psm1')
    Get-Item -LiteralPath (Join-Path $root 'SQLManiak.Windows.UpdateAudit.psd1')
    Get-ChildItem -LiteralPath (Join-Path $root 'Private') -Filter '*.ps1' -File
)
$trees=@(foreach ($source in $sources) {
    $tokens=$null;$errors=$null
    $ast=[System.Management.Automation.Language.Parser]::ParseFile($source.FullName,[ref]$tokens,[ref]$errors)
    if ($errors.Count -ne 0) { throw "Parse errors in $($source.Name)" }
    [pscustomobject]@{Name=$source.Name;Ast=$ast}
})
$allowed=@('Set-StrictMode','Join-Path','Export-ModuleMember','Where-Object','ForEach-Object','Sort-Object',
    'ConvertTo-Json','ConvertFrom-Json','ConvertTo-Csv','Get-Item','Get-Command','Add-Member','New-Object',
    'Get-CimInstance','Get-WindowsPackage','Invoke-Command','New-PSSessionOption','New-PSSession',
    'Receive-Job','Stop-Job','Remove-Job','Remove-PSSession','Start-Sleep','Out-Null','Write-Warning')
foreach ($tree in $trees) {
    $allowed+=@($tree.Ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst]},$true) | ForEach-Object Name)
}
foreach ($tree in $trees) {
    foreach ($command in $tree.Ast.FindAll({param($n) $n -is [System.Management.Automation.Language.CommandAst]},$true)) {
        $name=$command.GetCommandName()
        $syntax=$command.Extent.Text
        if ($command.InvocationOperator -eq 'Dot') {
            if ($tree.Name -eq 'SQLManiak.Windows.UpdateAudit.psm1' -and
                $syntax -cmatch '^\. \(Join-Path \$script:UpdateAuditWorkerRoot ''(InventoryCore|SystemState|RemoteCollection|BatchCollection|Snapshot|Compliance|FciComparison|HtmlReport)\.ps1''\)$') { continue }
            if ($tree.Name -eq 'RemoteCollection.ps1' -and $syntax -cmatch '^\. \(\[scriptblock\]::Create\(\$(Core|State)\)\)$') { continue }
            throw "Unexpected dot invocation in $($tree.Name)."
        }
        if ($command.InvocationOperator -eq 'Ampersand') {
            $first=$command.CommandElements[0]
            if ($tree.Name -eq 'InventoryCore.ps1' -and $first.Extent.Text -ceq '$Read') { continue }
            if ($tree.Name -eq 'BatchCollection.ps1' -and $first.Extent.Text -cin '$Start','$State','$Receive','$Cancel','$Cleanup','$Clock','$Pause') { continue }
            if ($tree.Name -eq 'RemoteCollection.ps1' -and $first -is [System.Management.Automation.Language.ScriptBlockExpressionAst]) { continue }
            throw "Unexpected dynamic invocation in $($tree.Name)."
        }
        if ($name -notin $allowed) { throw "Command outside reviewed allowlist in $($tree.Name): $name" }
        if ($name -eq 'New-Object' -and $syntax -cnotmatch '^New-Object -ComObject Microsoft\.Update\.(Session|SystemInfo) -ErrorAction Stop$') { throw 'Unexpected COM creation.' }
        if ($name -eq 'Get-CimInstance' -and $syntax -cnotmatch '^Get-CimInstance -ClassName Win32_(OperatingSystem|QuickFixEngineering)\b') { throw 'Unexpected CIM class.' }
        if ($name -eq 'Invoke-Command' -and ($tree.Name -notin 'RemoteCollection.ps1','BatchCollection.ps1' -or
            $syntax -cnotmatch '-ScriptBlock \$script:UpdateAuditRemoteWorker\b')) { throw 'Unexpected remote worker.' }
    }
    foreach ($member in $tree.Ast.FindAll({param($n) $n -is [System.Management.Automation.Language.InvokeMemberExpressionAst]},$true)) {
        if ($member.Member -isnot [System.Management.Automation.Language.StringConstantExpressionAst]) { throw "Dynamic method in $($tree.Name)." }
        $method=$member.Member.Value
        if ($method -in 'Search','Install','Download','CreateUpdateInstaller','CreateUpdateDownloader','CreateUpdateServiceManager','SetValue','DeleteValue','DeleteSubKey','DeleteSubKeyTree','CreateSubKey','WriteAllText','WriteAllBytes') {
            throw "Unexpected mutation/scan method in $($tree.Name): $method"
        }
        if ($method -eq 'OpenSubKey' -and ($member.Arguments.Count -ne 2 -or $member.Arguments[1].Extent.Text -cne '$false')) { throw 'Registry key opened without explicit read-only flag.' }
        if ($method -eq 'Create' -and $member.Expression.Extent.Text -ieq '[scriptblock]' -and
            ($tree.Name -ne 'RemoteCollection.ps1' -or $member.Arguments.Count -ne 1 -or $member.Arguments[0].Extent.Text -cnotin '$Core','$State')) { throw 'Unexpected scriptblock creation.' }
        if ($method -eq 'Open' -and $member.Expression.Extent.Text -ieq '[IO.File]') {
            if ($member.Arguments.Count -ne 4 -or $member.Arguments[1].Extent.Text -cnotin '[IO.FileMode]::Open','[IO.FileMode]::CreateNew') { throw 'Unexpected file mode.' }
            if ($member.Arguments[1].Extent.Text -ceq '[IO.FileMode]::Open' -and $member.Arguments[2].Extent.Text -cne '[IO.FileAccess]::Read') { throw 'Unexpected file access.' }
            if ($member.Arguments[1].Extent.Text -ceq '[IO.FileMode]::CreateNew' -and $tree.Name -notin 'SQLManiak.Windows.UpdateAudit.psm1','Snapshot.ps1','HtmlReport.ps1') { throw 'Unexpected file creation site.' }
        }
    }
}
Write-Output "WU-04A AST: PASS ($($sources.Count) module source files)"
& (Join-Path $PSScriptRoot 'Test-WU03D.ps1')
$config=New-PesterConfiguration
$config.Run.Path=Join-Path $PSScriptRoot 'Security.Tests.ps1'
$config.Run.PassThru=$true
$config.Output.Verbosity='Detailed'
$result=Invoke-Pester -Configuration $config
if ($result.Result -ne 'Passed' -or $result.FailedCount -ne 0 -or $result.SkippedCount -ne 0 -or $result.PassedCount -ne 12 -or $result.TotalCount -ne 12) { throw 'Pester gate failed or expected tests were not run.' }
Write-Output "WU-04A Pester: PASS ($($result.PassedCount) passed, $($result.SkippedCount) skipped)"
$diagnostics=@(Invoke-ScriptAnalyzer -Path $root -Recurse -ErrorAction Stop)
if ($diagnostics.Count -gt 0) {$diagnostics | Select-Object RuleName,Severity,ScriptName,Line | Format-Table -AutoSize | Out-Host}
$securityRules=@('PSAvoidUsingInvokeExpression','PSAvoidUsingPlainTextForPassword','PSAvoidUsingConvertToSecureStringWithPlainText','PSAvoidUsingUsernameAndPasswordParams','PSAvoidAssignmentToAutomaticVariable')
$blocking=@($diagnostics | Where-Object {$_.Severity -in 'Error','ParseError' -or $_.RuleName -in $securityRules})
if ($blocking.Count -gt 0) { throw "PSScriptAnalyzer has $($blocking.Count) blocking diagnostics." }
Write-Output "WU-04A PSScriptAnalyzer: PASS ($($diagnostics.Count) nonblocking diagnostics for review)"
Write-Output 'WU-04A: PASS (offline regression, AST guard, Pester, analyzer policy; live integration NOT RUN)'
