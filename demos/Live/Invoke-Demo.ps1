#Requires -Version 7.6
[CmdletBinding(DefaultParameterSetName='RunId')]
param(
    [Parameter(Mandatory,ParameterSetName='RunId')]
    [Parameter(ParameterSetName='List')]
    [Parameter(Mandatory,ParameterSetName='Instructor')]
    [Parameter(Mandatory,ParameterSetName='Expected')]
    [Parameter(Mandatory,ParameterSetName='RunSql')]
    [ValidatePattern('^\d{3}$')][string]$Id,

    [Parameter(Mandatory,ParameterSetName='RunGroup')]
    [Parameter(ParameterSetName='List')]
    [ValidateSet('Language','ProfessionalScripting','Performance','Administration','Security','Integration')]
    [string]$Group,

    [Parameter(Mandatory,ParameterSetName='List')][switch]$List,
    [Parameter(Mandatory,ParameterSetName='Preflight')][switch]$Preflight,
    [Parameter(Mandatory,ParameterSetName='Instructor')][switch]$ShowInstructor,
    [Parameter(Mandatory,ParameterSetName='Expected')][switch]$ShowExpectedOutput,
    [Parameter(ParameterSetName='RunId')]
    [Parameter(ParameterSetName='RunGroup')][switch]$ContinueOnError,
    [Parameter(ParameterSetName='RunId')]
    [Parameter(ParameterSetName='RunGroup')]
    [Parameter(ParameterSetName='List')]
    [Parameter(ParameterSetName='Preflight')]
    [Parameter(ParameterSetName='Instructor')]
    [Parameter(ParameterSetName='Expected')]
    [Parameter(ParameterSetName='RunSql')][switch]$PassThru,

    [Parameter(Mandatory,ParameterSetName='RunSql')][ValidateNotNullOrEmpty()][string]$ServerInstance,
    [Parameter(ParameterSetName='RunSql')][ValidateNotNullOrEmpty()][string]$Database = 'master',
    [Parameter(ParameterSetName='RunSql')][PSCredential]$Credential,
    [Parameter(Mandatory,ParameterSetName='RunSql')][switch]$ApproveSqlLab,
    [Parameter(ParameterSetName='RunSql')][switch]$TrustLabCertificate
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$PSNativeCommandUseErrorActionPreference = $false

$Mode = $PSCmdlet.ParameterSetName
if ($Mode -eq 'RunSql') {
    if ($Id -cne '030') { throw 'SQL parameters require explicit demo 030' }
    if (-not $ApproveSqlLab) { throw 'Explicit SQL LAB approval required' }
    if ([string]::IsNullOrWhiteSpace($ServerInstance) -or [string]::IsNullOrWhiteSpace($Database)) {
        throw 'Explicit SQL endpoint and nonempty database required'
    }
    # Accept a single server name or IPv4 address, optionally a named instance or port.
    # Reject connection strings, multiple hosts, whitespace and provider-specific aliases.
    if ($ServerInstance -notmatch '\A(?:tcp:)?[A-Za-z0-9][A-Za-z0-9.-]*(?:\\[A-Za-z0-9_]+|,[0-9]{1,5})?\z') {
        throw 'Invalid SQL endpoint format'
    }
    if ($ServerInstance -match ',([0-9]{1,5})\z' -and ([int]$Matches[1] -lt 1 -or [int]$Matches[1] -gt 65535)) {
        throw 'Invalid SQL endpoint port'
    }
    if ($TrustLabCertificate -and $ServerInstance -notmatch '\A(?:tcp:)?127\.0\.0\.1,[0-9]{1,5}\z') {
        throw 'SQL certificate trust exception requires explicit IPv4 loopback TCP endpoint'
    }
    if ($PSBoundParameters.ContainsKey('Credential') -and ($null -eq $Credential -or [string]::IsNullOrWhiteSpace($Credential.UserName) -or $Credential.Password.Length -eq 0)) {
        throw 'Invalid SQL credential object'
    }
}
foreach ($SwitchName in 'List','Preflight','ShowInstructor','ShowExpectedOutput') {
    if ($PSBoundParameters.ContainsKey($SwitchName) -and -not $PSBoundParameters[$SwitchName]) {
        throw "Explicit false mode switch: $SwitchName"
    }
}
$Catalog = @(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'catalog.json') -Raw | ConvertFrom-Json)
$Ids = @(1..30 | ForEach-Object { '{0:D3}' -f $_ })
if ($Catalog.Count -ne 30 -or @(Compare-Object $Ids @($Catalog.id) -CaseSensitive).Count) {
    throw 'Invalid runner catalog'
}
$Root = [IO.Path]::GetFullPath($PSScriptRoot)
$Prefix = $Root.TrimEnd([IO.Path]::DirectorySeparatorChar,[IO.Path]::AltDirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
$Comparison = if ($IsWindows) { [StringComparison]::OrdinalIgnoreCase } else { [StringComparison]::Ordinal }
function Get-DemoPath {
    param($Demo)
    $Relative = [string]$Demo.path
    if ($Relative -cnotmatch '^(Language|ProfessionalScripting|Performance|Administration|Security|Integration)/Demo-\d{3}-[A-Za-z0-9]+/Demo\.ps1$' -or
        $Relative -cne "$($Demo.group)/Demo-$($Demo.id)-$($Demo.name)/Demo.ps1") {
        throw "Invalid catalog path for demo $($Demo.id)"
    }
    $Path = [IO.Path]::GetFullPath((Join-Path $Root $Relative))
    if (-not $Path.StartsWith($Prefix,$Comparison)) { throw 'Catalog path outside Live root' }
    $Path
}
# Validate catalog paths before preflight or execution.
foreach ($Demo in $Catalog) { $null = Get-DemoPath $Demo }

$Selected = @($Catalog | Where-Object {
    (-not $Id -or $_.id -ceq $Id) -and (-not $Group -or $_.group -eq $Group)
} | Sort-Object id)
if ($Selected.Count -eq 0) { throw 'No matching demonstration' }

if ($Mode -eq 'List') {
    if ($PassThru) { return $Selected }
    $Selected | Select-Object id,name,group,minutes | Format-Table -AutoSize | Out-Host
    return
}
if ($Mode -eq 'Preflight') {
    & (Join-Path $Root 'Test-DemoEnvironment.ps1') -PassThru:$PassThru
    return
}
if ($Mode -in @('Instructor','Expected')) {
    $FileName = if ($Mode -eq 'Instructor') { 'INSTRUCTOR.md' } else { 'EXPECTED-OUTPUT.md' }
    $File = Join-Path (Split-Path -Parent (Get-DemoPath $Selected[0])) $FileName
    $Content = Get-Content -LiteralPath $File -Raw
    if ($PassThru) { return $Content }
    Write-Host $Content
    return
}

$EnvironmentReport = if ($Mode -eq 'RunSql') {
    & (Join-Path $Root 'Test-DemoEnvironment.ps1') -SqlInstance $ServerInstance -ApproveSqlLab -PassThru
} else {
    & (Join-Path $Root 'Test-DemoEnvironment.ps1') -PassThru
}
$Exe = Join-Path $PSHOME $(if ($IsWindows) { 'pwsh.exe' } else { 'pwsh' })
if ($Mode -ne 'RunSql' -and -not $EnvironmentReport.Checks.ChildPwsh) { throw 'Child PowerShell executable unavailable' }
$Results = [Collections.Generic.List[object]]::new()
$StopAfterFailure = $false
foreach ($Demo in $Selected) {
    $Check = @($EnvironmentReport.Demos | Where-Object Id -ceq $Demo.id)
    if ($Check.Count -ne 1) { throw 'Unexpected preflight result' }
    $Status = 'SKIP'
    $Reason = ''
    $ExitCode = $null
    $DurationMs = $null
    $ExecutionMode = 'None'
    $SqlHealth = $null
    $ErrorId = $null

    if ($StopAfterFailure) { $Reason = 'Not run after previous failure' }
    elseif ($Demo.id -ceq '030' -and $Mode -ne 'RunSql') { $Reason = 'SQL execution requires explicit endpoint and LAB approval; no connection attempted' }
    elseif ($Mode -eq 'RunSql') {
        if ($Check[0].Status -eq 'BLOCKED' -or -not $EnvironmentReport.Checks.SqlCommandParametersAvailable -or -not $EnvironmentReport.Checks.SqlLabDeclared) {
            $Reason = 'SQL preflight requirements not satisfied; no connection attempted'
        }
        else {
            $ExecutionMode = 'InProcess'
            $Watch = [Diagnostics.Stopwatch]::StartNew()
            try {
                $SqlArgs = @{
                    ServerInstance = $ServerInstance
                    Database = $Database
                    TrustLabCertificate = [bool]$TrustLabCertificate
                    PassThru = $true
                }
                if ($null -ne $Credential) { $SqlArgs.Credential = $Credential }
                # Call operator creates script scope; no child process, serialization or password conversion.
                $Output = @(& (Get-DemoPath $Demo) @SqlArgs)
                if ($Output.Count -ne 1 -or $null -eq $Output[0].Connection -or @($Output[0].VisibleDatabases).Count -lt 1) {
                    throw 'Unexpected SQL demo report'
                }
                $ExpectedAuth = if ($null -ne $Credential) { 'SQL' } else { 'Integrated' }
                if ($Output[0].AuthenticationRequested -cne $ExpectedAuth -or
                    $Output[0].EncryptionRequested -cne 'Mandatory' -or
                    $Output[0].CertificateValidationRequested -ne (-not $TrustLabCertificate) -or
                    $Output[0].Connection.DatabaseName -ne $Database -or
                    ($ExpectedAuth -eq 'SQL' -and $Output[0].Connection.AuthScheme -ne 'SQL') -or
                    ($ExpectedAuth -eq 'Integrated' -and $Output[0].Connection.AuthScheme -notin @('KERBEROS','NTLM','NEGOTIATE'))) {
                    throw 'Unexpected SQL connection context'
                }
                $SqlHealth = $Output[0]
                $Status = 'PASS'
            }
            catch {
                $Status = 'FAIL'
                $Reason = 'SQL demo failed; inspect approved LAB diagnostics separately'
                $ErrorId = $_.Exception.GetType().FullName
            }
            finally {
                $Watch.Stop()
                $DurationMs = $Watch.ElapsedMilliseconds
                $SqlArgs = $null
            }
        }
    }
    elseif ($Check[0].Status -ne 'READY') {
        $Reason = "Preflight $($Check[0].Status): " + ((@($Check[0].Missing) + @($Check[0].Review)) -join '; ')
    }
    else {
        $ExecutionMode = 'ChildProcess'
        $Watch = [Diagnostics.Stopwatch]::StartNew()
        Write-Host "=== Demo $($Demo.id) — $($Demo.name) ==="
        try {
            # Output is for live presentation; do not capture secrets or mix with structured results.
            & $Exe -NoProfile -File (Get-DemoPath $Demo) | Out-Host
            $ExitCode = $LASTEXITCODE
            if ($ExitCode -eq 0) { $Status = 'PASS' }
            else { $Status = 'FAIL'; $Reason = "Child process exit code $ExitCode" }
        }
        catch {
            $Status = 'FAIL'
            $Reason = 'Child process invocation failed: ' + $_.Exception.GetType().Name
        }
        finally { $Watch.Stop(); $DurationMs = $Watch.ElapsedMilliseconds }
        if ($Status -eq 'FAIL' -and -not $ContinueOnError) { $StopAfterFailure = $true }
    }
    $Results.Add([pscustomobject]@{
        Id = $Demo.id; Name = $Demo.name; Group = $Demo.group
        Status = $Status; ExitCode = $ExitCode; DurationMs = $DurationMs; Reason = $Reason
        ExecutionMode = $ExecutionMode; SqlHealth = $SqlHealth; ErrorType = $ErrorId
    })
}
$Report = [pscustomobject]@{
    Results = $Results.ToArray()
    Summary = [pscustomobject]@{
        Total = $Results.Count
        Passed = @($Results | Where-Object Status -eq 'PASS').Count
        Failed = @($Results | Where-Object Status -eq 'FAIL').Count
        Skipped = @($Results | Where-Object Status -eq 'SKIP').Count
    }
}
if ($PassThru) { return $Report }
foreach ($Row in $Report.Results) {
    if ($null -ne $Row.SqlHealth) {
        $Row.SqlHealth.Connection | Format-List | Out-Host
        $Row.SqlHealth.VisibleDatabases | Format-Table -AutoSize | Out-Host
        $Row.SqlHealth | Select-Object AuthenticationRequested,EncryptionRequested,CertificateValidationRequested | Format-List | Out-Host
    }
}
$Report.Results | Select-Object Id,Name,Status,ExecutionMode,ExitCode,DurationMs,Reason | Format-Table -Wrap -AutoSize | Out-Host
$Report.Summary | Format-List | Out-Host
if ($Report.Summary.Failed -gt 0) { throw 'One or more demonstrations failed' }
if ($Mode -in @('RunId','RunSql') -and $Report.Summary.Skipped -gt 0) { throw 'Requested demonstration was skipped' }
