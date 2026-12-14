#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not $IsWindows) { throw 'Training release acceptance requires Windows LAB' }
$Runner = Join-Path $PSScriptRoot 'Invoke-Demo.ps1'
function Get-TempInventory {
    Get-ChildItem -LiteralPath ([IO.Path]::GetTempPath()) -Force |
        Where-Object Name -Match '^SQLManiak-(Demo|Preflight)-' |
        Select-Object -ExpandProperty FullName
}
$TempBefore = @(Get-TempInventory)
$JobsBefore = @(Get-Job | Select-Object -ExpandProperty InstanceId)
$PolicyBefore = Get-ExecutionPolicy -List | ConvertTo-Json -Compress
$EnvBefore = $env:SQLMANIAK_LAB_SQL_INSTANCE
$Stores = @('Cert:\CurrentUser\My','Cert:\CurrentUser\Root','Cert:\CurrentUser\TrustedPublisher','Cert:\LocalMachine\My','Cert:\LocalMachine\Root','Cert:\LocalMachine\TrustedPublisher')
function Get-CertInventory {
    foreach ($Store in $Stores) {
        Get-ChildItem -LiteralPath $Store | ForEach-Object { "$Store|$($_.Thumbprint)" }
    }
}
$CertBefore = @(Get-CertInventory)
& (Join-Path $PSScriptRoot 'Test-Demos.ps1')
$Catalog = @(& $Runner -List -PassThru)
if ($Catalog.Count -ne 30 -or ($Catalog | Measure-Object minutes -Sum).Sum -ne 196) { throw 'Unexpected catalog coverage' }
$Preflight = & $Runner -Preflight -PassThru
$Preflight.Demos | Select-Object Id,Status | Format-Table -AutoSize | Out-Host
if ($Preflight.Summary.Ready -ne 29 -or $Preflight.Summary.Blocked -ne 0 -or $Preflight.Summary.Review -ne 1 -or @($Preflight.Demos | Where-Object { $_.Id -eq '030' -and $_.Status -eq 'REVIEW' }).Count -ne 1) {
    throw 'Windows LAB preflight incomplete'
}
$Rows = @(foreach ($Group in 'Language','ProfessionalScripting','Performance','Administration','Security','Integration') {
    Write-Host "=== SMOKE $Group ==="
    $Report = & $Runner -Group $Group -ContinueOnError -PassThru
    $Report.Results
})
$Rows | Select-Object Id,Status,ExecutionMode,DurationMs,Reason | Format-Table -Wrap -AutoSize | Out-Host
$ExpectedIds = @(1..30 | ForEach-Object { '{0:D3}' -f $_ })
if ($Rows.Count -ne 30 -or @(Compare-Object $ExpectedIds @($Rows.Id)).Count -ne 0) { throw 'Unexpected execution coverage' }
foreach ($Row in $Rows) {
    if ($null -ne $Row.Signing -or $Row.PreviewRequested -or $null -ne $Row.SqlHealth) { throw 'Optional execution evidence unexpected' }
    if ($Row.Id -eq '030') {
        if ($Row.Status -ne 'SKIP' -or $Row.ExecutionMode -ne 'None') { throw 'Implicit SQL isolation regression' }
    } elseif ($Row.Status -ne 'PASS' -or $Row.ExecutionMode -ne 'ChildProcess' -or $Row.ExitCode -ne 0) { throw "Standard demonstration failed: $($Row.Id)" }
}
# Compare joined sorted inventories so empty collections are valid.
if ((@($TempBefore | Sort-Object) -join "`n") -cne (@(Get-TempInventory | Sort-Object) -join "`n")) { throw 'Temporary inventory changed' }
if ((@($JobsBefore | Sort-Object) -join "`n") -cne (@(Get-Job | Select-Object -ExpandProperty InstanceId | Sort-Object) -join "`n")) { throw 'Job inventory changed' }
if ((@($CertBefore | Sort-Object) -join "`n") -cne (@(Get-CertInventory | Sort-Object) -join "`n")) { throw 'Certificate inventory changed' }
if ($PolicyBefore -cne (Get-ExecutionPolicy -List | ConvertTo-Json -Compress)) { throw 'Execution policy changed' }
if ($EnvBefore -cne $env:SQLMANIAK_LAB_SQL_INSTANCE) { throw 'SQL environment changed' }
Write-Host 'CATALOG: 30 DEMOS / 196 MINUTES'
Write-Host 'STANDARD EXECUTION: 29/29 PASS'
Write-Host 'SQL IMPLICIT EXECUTION: 1 EXPECTED SKIP'
Write-Host 'OPTIONAL SIGNING AND PREVIEW: NOT REQUESTED'
Write-Host 'TEMP / JOB / CERTIFICATE / POLICY / SQL ENVIRONMENT: UNCHANGED'
Write-Host 'TRAINING RELEASE SMOKE: PASS' -ForegroundColor Green
