#Requires -Version 7.6
[CmdletBinding()]
param(
    [string]$SqlInstance,
    [switch]$ApproveSqlLab,
    [switch]$PassThru
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$Catalog = @(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'catalog.json') -Raw | ConvertFrom-Json)
$Ids = @(1..30 | ForEach-Object { '{0:D3}' -f $_ })
if ($Catalog.Count -ne 30 -or @(Compare-Object $Ids @($Catalog.id) -CaseSensitive).Count) {
    throw 'Invalid preflight catalog'
}

function Test-AvailableCommand {
    param([string]$Name)
    $null -ne (Get-Command -Name $Name -ErrorAction SilentlyContinue | Select-Object -First 1)
}

$Pwsh = Join-Path $PSHOME $(if ($IsWindows) { 'pwsh.exe' } else { 'pwsh' })
$HasPwsh = Test-Path -LiteralPath $Pwsh -PathType Leaf
$HasThreadJob = Test-AvailableCommand 'Start-ThreadJob'
$HasJob = Test-AvailableCommand 'Start-Job'
$HasCim = Test-AvailableCommand 'Get-CimInstance'
$HasService = Test-AvailableCommand 'Get-Service'
$HasEvent = Test-AvailableCommand 'Get-WinEvent'
$HasSignature = (Test-AvailableCommand 'Get-AuthenticodeSignature') -and (Test-AvailableCommand 'Set-AuthenticodeSignature')
$HasCert = $IsWindows -and ($null -ne (Get-PSProvider -PSProvider Certificate -ErrorAction SilentlyContinue))
$Pester = @(Get-Module -ListAvailable -Name Pester | Where-Object Version -ge ([version]'5.0') | Sort-Object Version -Descending)
$SqlModules = @(Get-Module -ListAvailable -Name SqlServer | Sort-Object Version -Descending)
$SqlCommand = Get-Command Invoke-Sqlcmd -ErrorAction SilentlyContinue | Select-Object -First 1
$SqlParameterReady = $false
if ($null -ne $SqlCommand -and $null -ne $SqlCommand.Parameters) {
    $SqlParameterReady = @('Encrypt','TrustServerCertificate','Credential','OutputAs','AbortOnError','ConnectionTimeout','QueryTimeout' |
        Where-Object { -not $SqlCommand.Parameters.ContainsKey($_) }).Count -eq 0
}

# One owned file, no recursive removal and no arbitrary target path.
$TempOK = $false
$TempCleanupOK = $true
$Probe = Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Preflight-' + [guid]::NewGuid().ToString('N') + '.tmp')
$Owned = $false
$Stream = $null
try {
    $Stream = [IO.File]::Open($Probe, [IO.FileMode]::CreateNew, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    $Owned = $true
    $Stream.WriteByte(42)
    $Stream.Flush()
    $Stream.Position = 0
    $TempOK = ($Stream.ReadByte() -eq 42)
}
catch { $TempOK = $false }
finally {
    if ($null -ne $Stream) { $Stream.Dispose() }
    if ($Owned) {
        try {
            [IO.File]::Delete($Probe)
            $TempCleanupOK = -not (Test-Path -LiteralPath $Probe)
        }
        catch { $TempCleanupOK = $false }
    }
}
if (-not $TempCleanupOK) { throw 'Preflight temporary probe cleanup failed' }

$EndpointPresent = -not [string]::IsNullOrWhiteSpace($SqlInstance)
# Environment fallback is intentionally not accepted as approval.
$LabDeclared = $EndpointPresent -and [bool]$ApproveSqlLab
$Checks = [ordered]@{
    PowerShell = [string]$PSVersionTable.PSVersion
    Runtime = [Runtime.InteropServices.RuntimeInformation]::FrameworkDescription
    Windows = $IsWindows
    Platform = [string]$PSVersionTable.Platform
    ChildPwsh = $HasPwsh
    WindowsPowerShell = ($IsWindows -and (Test-AvailableCommand 'powershell.exe'))
    BackgroundJob = $HasJob
    ThreadJob = $HasThreadJob
    Cim = $HasCim
    Services = $HasService
    EventLog = $HasEvent
    CertificateProvider = $HasCert
    AuthenticodeCommands = $HasSignature
    Pester5Available = ($Pester.Count -gt 0)
    PesterVersion = $(if ($Pester.Count) { [string]$Pester[0].Version } else { $null })
    SqlServerModuleAvailable = ($SqlModules.Count -gt 0)
    SqlServerVersion = $(if ($SqlModules.Count) { [string]$SqlModules[0].Version } else { $null })
    SqlCommandParametersAvailable = $SqlParameterReady
    Git = (Test-AvailableCommand 'git')
    Docker = (Test-AvailableCommand 'docker')
    TempReadWrite = $TempOK
    TempCleanup = $TempCleanupOK
    InteractiveHint = [Environment]::UserInteractive
    SqlEndpointExplicit = $EndpointPresent
    SqlLabDeclared = $LabDeclared
    SqlConnectionTested = $false
}

$WindowsIds = @('016','019','022','023','024')
$TempIds = @('009','010','020','021','022','024','027','029')
$Rows = @(foreach ($Demo in $Catalog) {
    $Missing = [Collections.Generic.List[string]]::new()
    $Review = [Collections.Generic.List[string]]::new()
    $Optional = [Collections.Generic.List[string]]::new()
    if ($Demo.id -in $WindowsIds -and -not $IsWindows) { $Missing.Add('Windows required') }
    if ($Demo.id -in $TempIds -and -not $TempOK) { $Missing.Add('Temporary file read/write failed') }
    if ($Demo.id -in @('001','012','013','028') -and -not $HasPwsh -and $Demo.id -ne '001') { $Missing.Add('Child pwsh unavailable') }
    if ($Demo.id -in @('012','013') -and -not $HasJob) { $Missing.Add('Start-Job unavailable') }
    if ($Demo.id -in @('013','026') -and -not $HasThreadJob) { $Missing.Add('Start-ThreadJob unavailable') }
    switch ($Demo.id) {
        '001' { if (-not $Checks.WindowsPowerShell) { $Optional.Add('Windows PowerShell comparison unavailable') } }
        '016' { if (-not $HasCim) { $Missing.Add('Get-CimInstance unavailable') } }
        '017' { $Optional.Add('Loopback ICMP/TCP behavior not tested') }
        '018' { if ($IsWindows -and -not $HasService) { $Missing.Add('Get-Service unavailable') } }
        '019' { if (-not $HasEvent) { $Missing.Add('Get-WinEvent unavailable') } }
        '023' { if (-not $HasCert) { $Missing.Add('Certificate provider unavailable') } }
        '024' {
            if (-not $HasSignature) { $Missing.Add('Authenticode commands unavailable') }
            $Optional.Add('Optional signing certificate not evaluated')
        }
        '026' { $Optional.Add('Loopback HTTP behavior not tested') }
        '027' { $Optional.Add('Browser preview and HTML association not tested') }
        '028' {
            if (-not $Checks.Git) { $Optional.Add('Git unavailable') }
            if (-not $Checks.Docker) { $Optional.Add('Docker unavailable') }
        }
        '029' { if (-not $Checks.Pester5Available) { $Missing.Add('Pester >= 5 required') } }
        '030' {
            if (-not $Checks.SqlServerModuleAvailable) { $Missing.Add('SqlServer module unavailable') }
            elseif (-not $SqlParameterReady) { $Review.Add('Invoke-Sqlcmd parameter compatibility not confirmed') }
            if (-not $LabDeclared) { $Review.Add('Explicit SQL endpoint and instructor LAB declaration required') }
            $Review.Add('SQL reachability, authentication and TLS not tested')
        }
    }
    $Folder = Split-Path -Parent (Join-Path $PSScriptRoot $Demo.path)
    foreach ($File in 'Demo.ps1','README.md','INSTRUCTOR.md','EXPECTED-OUTPUT.md') {
        if (-not (Test-Path -LiteralPath (Join-Path $Folder $File) -PathType Leaf)) { $Missing.Add("Missing $File") }
    }
    $Status = if ($Missing.Count) { 'BLOCKED' } elseif ($Review.Count) { 'REVIEW' } else { 'READY' }
    [pscustomobject]@{
        Id = $Demo.id; Name = $Demo.name; Group = $Demo.group; Status = $Status
        Missing = $Missing.ToArray(); Review = $Review.ToArray(); Optional = $Optional.ToArray()
    }
})
$Report = [pscustomobject]@{
    Checks = [pscustomobject]$Checks
    Demos = $Rows
    Summary = [pscustomobject]@{
        Total = $Rows.Count
        Ready = @($Rows | Where-Object Status -eq 'READY').Count
        Blocked = @($Rows | Where-Object Status -eq 'BLOCKED').Count
        Review = @($Rows | Where-Object Status -eq 'REVIEW').Count
    }
}
if ($PassThru) { return $Report }
$Report.Checks | Format-List | Out-Host
$Rows | Select-Object Id,Name,Status,@{n='Notes';e={ (@($_.Missing)+@($_.Review)+@($_.Optional)) -join '; ' }} | Format-Table -Wrap -AutoSize | Out-Host
$Report.Summary | Format-List | Out-Host
Write-Host 'Preflight inventory complete; execution readiness is not proven.'
