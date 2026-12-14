#Requires -Version 7.6
[CmdletBinding()]
param([switch]$ExecuteLocal,[ValidateSet('WINPS51','PS76_WINDOWS','PS76_LINUX')][string]$Profile,[string[]]$ScenarioId,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if ($PSVersionTable.PSVersion.Major -ne 7 -or $PSVersionTable.PSVersion.Minor -ne 6 -or -not [Environment]::Is64BitProcess -or (-not $IsWindows -and -not $IsLinux)) { throw 'Controller requires 64-bit PowerShell 7.6 on Windows or Linux' }
$root=Split-Path -Parent $PSScriptRoot
$planPath=Join-Path $root 'docs/compatibility/training-runtime-scenarios.json'
$bindingPath=Join-Path $root 'docs/compatibility/local-runtime-bindings.json'
$worker=Join-Path $PSScriptRoot 'Invoke-TrainingRuntimeWorker.ps1'
$plan=Get-Content -LiteralPath $planPath -Raw -Encoding UTF8 | ConvertFrom-Json
$bindings=Get-Content -LiteralPath $bindingPath -Raw -Encoding UTF8 | ConvertFrom-Json
$planHash=(Get-FileHash -LiteralPath $planPath).Hash
$bindingHash=(Get-FileHash -LiteralPath $bindingPath).Hash
if (-not $Profile) { $Profile=if ($IsWindows) {'PS76_WINDOWS'} else {'PS76_LINUX'} }
if (($IsWindows -and $Profile -eq 'PS76_LINUX') -or (-not $IsWindows -and $Profile -ne 'PS76_LINUX')) { throw 'Profile and host mismatch' }
$exe=if ($Profile -eq 'WINPS51') { Join-Path $env:SystemRoot 'System32/WindowsPowerShell/v1.0/powershell.exe' } elseif ($IsWindows) { Join-Path $PSHOME 'pwsh.exe' } else { Join-Path $PSHOME 'pwsh' }
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'PowerShell executable unavailable' }
if ($plan.schemaVersion -ne 1 -or $plan.mode -cne 'TRAINING_PLAN_ONLY' -or $plan.executionPolicy -cne 'DENY_ALL' -or $plan.scenarios.Count -ne 24 -or $bindings.bindings.Count -ne 18 -or $bindings.mode -cne 'REVIEWED_LOCAL_FIXTURES') { throw 'Invalid training inputs' }
$allowed=@('RT01','RT02','RT03','RT04','RT05','RT06','RT07','RT08','RT09','RT10','RT11','RT12','RT13','RT14','RT15','RT16','RT18','RT24')
$seen=@{}
foreach ($s in $plan.scenarios) {
    if ($s.id -cnotmatch '^RT(?:0[1-9]|1[0-9]|2[0-4])$' -or $seen.ContainsKey($s.id) -or $s.approval -cne 'DENIED' -or $s.execution -cne 'NOT_TESTED' -or $s.network -cne 'DENIED' -or $s.timeoutSeconds -ne 30) { throw 'Invalid scenario policy' }
    if (($s.id -cin $allowed) -ne ($s.route -ceq 'LOCAL')) { throw 'Scenario route mismatch' }
    $seen.Add($s.id,$true)
}
if ($ScenarioId) {
    foreach ($id in $ScenarioId) { if ($id -cnotin @($plan.scenarios.id)) { throw 'Unknown scenario ID' } }
    if (@($ScenarioId | Sort-Object -Unique).Count -ne $ScenarioId.Count) { throw 'Duplicate scenario selection' }
}
$hashes=[ordered]@{}
foreach ($id in $allowed) {
    $b=@($bindings.bindings | Where-Object id -CEQ $id)
    $s=@($plan.scenarios | Where-Object id -CEQ $id)
    if ($b.Count -ne 1 -or $s.Count -ne 1 -or $b[0].path -cnotmatch ('^demos/Runtime/'+$id+'-[A-Za-z]+\.ps1$') -or $b[0].assertionId -cne $s[0].assertionId) { throw 'Invalid local fixture binding' }
    $hashes[$b[0].path]=(Get-FileHash -LiteralPath (Join-Path $root $b[0].path)).Hash
}
$workerHash=(Get-FileHash -LiteralPath $worker).Hash
$runId=[guid]::NewGuid().ToString()
$rows=@(foreach ($s in $plan.scenarios) {
    if ($ScenarioId -and $s.id -cnotin $ScenarioId) { continue }
    $status='BLOCKED';$reason='PLATFORM_LAB_REQUIRES_REVIEW';$duration=0;$engine=$null
    if ($Profile -cnotin $s.profiles) { $status='SKIPPED';$reason='PROFILE_NOT_PLANNED' }
    elseif ($s.id -cin $allowed) {
        $reason='EXPLICIT_LOCAL_OPT_IN_REQUIRED'
        if ($ExecuteLocal) {
            $psi=[Diagnostics.ProcessStartInfo]::new()
            $psi.FileName=$exe
            $psi.UseShellExecute=$false
            $psi.RedirectStandardOutput=$true
            $psi.RedirectStandardError=$true
            $psi.CreateNoWindow=$true
            foreach ($arg in @('-NoLogo','-NoProfile','-NonInteractive','-File',$worker,'-ScenarioId',$s.id,'-ExpectedProfile',$Profile)) { $psi.ArgumentList.Add($arg) }
            $p=[Diagnostics.Process]::new();$p.StartInfo=$psi
            $sw=[Diagnostics.Stopwatch]::StartNew()
            try {
                if (-not $p.Start()) { throw 'Unable to start worker' }
                $stdout=$p.StandardOutput.ReadToEndAsync()
                $stderr=$p.StandardError.ReadToEndAsync()
                if (-not $p.WaitForExit(30000)) {
                    $p.Kill($true)
                    if (-not $p.WaitForExit(5000)) { throw 'Worker termination failed' }
                    $status='TIMEOUT';$reason='WORKER_TIMEOUT'
                } else {
                    if (-not $stdout.Wait(5000) -or -not $stderr.Wait(5000)) { throw 'Worker stream completion failed' }
                    $expected='TRAINING_PASS|'+$s.id+'|'+$s.assertionId
                    $parts=$stdout.Result.Trim().Split('|')
                    if ($p.ExitCode -eq 0 -and $parts.Count -eq 8 -and ($parts[0..2] -join '|') -ceq $expected -and $parts[3] -ceq $Profile -and [string]::IsNullOrWhiteSpace($stderr.Result)) {
                        $version=[version]$parts[4]
                        $valid=if ($Profile -ceq 'WINPS51') {$version.Major -eq 5 -and $version.Minor -eq 1 -and $parts[5] -ceq 'Desktop' -and $parts[6] -ceq 'Windows'} else {$version.Major -eq 7 -and $version.Minor -eq 6 -and $parts[5] -ceq 'Core' -and $parts[6] -ceq $(if ($Profile -ceq 'PS76_LINUX') {'Linux'} else {'Windows'})}
                        if (-not $valid -or $parts[7] -cne '64') { throw 'Invalid worker engine identity' }
                        $engine=[pscustomobject]@{version=$parts[4];edition=$parts[5];os=$parts[6];bits=64}
                        $status='PASS';$reason='ASSERTION_AND_CLEANUP_PASS'
                    }
                    else { $status='FAIL';$reason='WORKER_OR_ASSERTION_FAILED';Write-Warning ('Worker failure: '+$s.id+'; exit='+$p.ExitCode) }
                }
            } finally { $sw.Stop();$p.Dispose() }
            $duration=$sw.ElapsedMilliseconds
        }
    }
    [pscustomobject]@{scenarioId=$s.id;profileId=$Profile;assertionId=$s.assertionId;status=$status;reason=$reason;durationMs=$duration;engine=$engine}
})
if ((Get-FileHash -LiteralPath $planPath).Hash -cne $planHash -or (Get-FileHash -LiteralPath $bindingPath).Hash -cne $bindingHash -or (Get-FileHash -LiteralPath $worker).Hash -cne $workerHash) { throw 'Runtime inputs changed' }
foreach ($path in $hashes.Keys) { if ((Get-FileHash -LiteralPath (Join-Path $root $path)).Hash -cne $hashes[$path]) { throw 'Runtime fixture changed' } }
if (-not $OutputRoot) { $OutputRoot=Join-Path $root 'artifacts/phase-01c4d' }
$out=Join-Path ($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputRoot)) $runId
$null=New-Item -ItemType Directory -Path $out
$report=[ordered]@{schemaVersion=2;mode='TRAINING_FIXTURE_RESULTS';runId=$runId;profileId=$Profile;controllerVersion=$PSVersionTable.PSVersion.ToString();executionRequested=[bool]$ExecuteLocal;planSha256=$planHash;bindingsSha256=$bindingHash;workerSha256=$workerHash;fixtureHashes=$hashes;records=$rows}
$report | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $out 'training-results.json') -Encoding utf8
$rows | Select-Object scenarioId,profileId,assertionId,status,reason,durationMs,@{n='engineVersion';e={if ($_.engine) {$_.engine.version}}},@{n='engineEdition';e={if ($_.engine) {$_.engine.edition}}},@{n='engineOS';e={if ($_.engine) {$_.engine.os}}},@{n='engineBits';e={if ($_.engine) {$_.engine.bits}}} | Export-Csv -LiteralPath (Join-Path $out 'training-results.csv') -NoTypeInformation -Encoding utf8
$rows | Format-Table scenarioId,status,reason,durationMs -AutoSize | Out-Host
Write-Host "Output: $out"
if (@($rows | Where-Object status -in @('FAIL','TIMEOUT')).Count -gt 0) { throw 'One or more training fixtures failed' }
