#Requires -Version 7.6
[CmdletBinding()]
param(
    [ValidateRange(1,365)][int]$WarningDays = 30,
    [switch]$IncludeIdentity,
    [switch]$PassThru
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not $IsWindows) { throw 'Windows certificate provider required' }

$Now = Get-Date
function Get-LabValidity {
    param([datetime]$NotBefore, [datetime]$NotAfter)
    if ($NotAfter -le $Now) { return 'Expired' }
    if ($NotBefore -gt $Now) { return 'NotYetValid' }
    if ($NotAfter -le $Now.AddDays($WarningDays)) { return 'ExpiringSoon' }
    return 'ValidByDate'
}
$Stores = @(foreach ($Path in 'Cert:\CurrentUser\My', 'Cert:\LocalMachine\Root') {
    $Rows = @(Get-ChildItem -LiteralPath $Path | ForEach-Object {
        $Row = [ordered]@{
            NotBefore = $_.NotBefore
            NotAfter = $_.NotAfter
            DaysLeft = [int][Math]::Floor(($_.NotAfter - $Now).TotalDays)
            Status = Get-LabValidity -NotBefore $_.NotBefore -NotAfter $_.NotAfter
        }
        if ($IncludeIdentity) { $Row.Subject = $_.Subject; $Row.Thumbprint = $_.Thumbprint }
        [pscustomobject]$Row
    } | Sort-Object NotAfter)
    [pscustomobject]@{
        Store = $Path
        Count = $Rows.Count
        Certificates = $Rows
        Summary = @($Rows | Group-Object Status | Select-Object Name,Count)
    }
})
# Deterministic fixtures also exercise rare validity states.
$Fixtures = @(
    [pscustomobject]@{ Expected = 'Expired'; NotBefore = $Now.AddDays(-10); NotAfter = $Now.AddDays(-1) }
    [pscustomobject]@{ Expected = 'NotYetValid'; NotBefore = $Now.AddDays(1); NotAfter = $Now.AddDays(400) }
    [pscustomobject]@{ Expected = 'ExpiringSoon'; NotBefore = $Now.AddDays(-1); NotAfter = $Now.AddHours(12) }
    [pscustomobject]@{ Expected = 'ValidByDate'; NotBefore = $Now.AddDays(-1); NotAfter = $Now.AddDays(400) }
)
$Checks = @(foreach ($Fixture in $Fixtures) {
    $Actual = Get-LabValidity -NotBefore $Fixture.NotBefore -NotAfter $Fixture.NotAfter
    [pscustomobject]@{ Expected = $Fixture.Expected; Actual = $Actual; Passed = ($Actual -ceq $Fixture.Expected) }
})
if (@($Checks | Where-Object { -not $_.Passed }).Count) { throw 'Validity fixture failed' }
$Report = [pscustomobject]@{ CheckedAt = $Now; WarningDays = $WarningDays; Stores = $Stores; FixtureChecks = $Checks }
if ($PassThru) { return $Report }
foreach ($Store in $Stores) {
    Write-Host "`n=== $($Store.Store) | Count: $($Store.Count) ==="
    $Store.Summary | Format-Table -AutoSize | Out-Host
    $Store.Certificates | Select-Object -First 10 | Format-Table -AutoSize | Out-Host
}
Write-Host '=== VALIDITY FIXTURES ==='
$Checks | Format-Table -AutoSize | Out-Host
