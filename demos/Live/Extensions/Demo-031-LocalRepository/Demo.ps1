#Requires -Version 7.6
[CmdletBinding()]
param([switch]$ApproveLabRepository)
$ErrorActionPreference = 'Stop'
if (-not $ApproveLabRepository) { throw 'Explicit LAB repository approval required' }
Import-Module Microsoft.PowerShell.PSResourceGet -ErrorAction Stop
$Suffix = [guid]::NewGuid().ToString('N')
$Name = "SQLManiakLab$Suffix"
$Root = Join-Path ([IO.Path]::GetTempPath()) "SQLManiak-Demo-$Suffix"
$Feed = Join-Path $Root 'Feed'
$Source = Join-Path $Root 'Source'
$Download = Join-Path $Root 'Download'
$ScriptName = 'Get-SQLManiakLabStatus'
$ScriptPath = Join-Path $Source "$ScriptName.ps1"
$Registered = $false
$Owned = $false
$Before = @(Get-PSResourceRepository | Sort-Object Name | Select-Object Name,Uri,Trusted,Priority,ApiVersion)
try {
    New-Item -ItemType Directory -Path $Root | Out-Null
    $Owned = $true
    New-Item -ItemType Directory -Path $Feed,$Source,$Download | Out-Null
    Register-PSResourceRepository -Name $Name -Uri $Feed
    $Registered = $true
    Get-PSResourceRepository -Name $Name | Format-List Name,Uri,Trusted,Priority | Out-Host
    New-PSScriptFileInfo -Path $ScriptPath -Version '1.0.0' -Author 'SQLManiak' -Description 'Offline training script'
    Add-Content -LiteralPath $ScriptPath -Value "Write-Output 'LAB-OK'" -Encoding utf8
    Test-PSScriptFileInfo -Path $ScriptPath | Out-Host
    Publish-PSResource -Path $ScriptPath -Repository $Name
    $Found = @(Find-PSResource -Name $ScriptName -Version '1.0.0' -Repository $Name)
    $Found | Format-Table Name,Version,Repository,Type -AutoSize | Out-Host
    if ($Found.Count -ne 1 -or $Found[0].Name -ne $ScriptName) { throw 'Resource discovery failed' }
    Save-PSResource -Name $ScriptName -Version '1.0.0' -Repository $Name -Path $Download -TrustRepository
    $Saved = @(Get-ChildItem -LiteralPath $Download -Recurse -File -Filter "$ScriptName.ps1")
    if ($Saved.Count -ne 1) { throw 'Saved script missing or ambiguous' }
    $HashMatches = (Get-FileHash -LiteralPath $ScriptPath).Hash -eq (Get-FileHash -LiteralPath $Saved[0].FullName).Hash
    if (-not $HashMatches) { throw 'Downloaded script hash differs' }
    # Do not execute a downloaded artifact or modify PATH/install scope.
    $PackageCount = @(Get-ChildItem -LiteralPath $Feed -File -Filter '*.nupkg').Count
    if ($PackageCount -ne 1) { throw 'Expected exactly one package' }
    [pscustomobject]@{ Name=$ScriptName; Version='1.0.0'; Packages=$PackageCount; HashMatches=$HashMatches }
}
finally {
    try {
        if ($Registered) { Unregister-PSResourceRepository -Name $Name -Confirm:$false }
    }
    finally {
        if ($Owned) { Remove-Item -LiteralPath $Root -Recurse -Force }
    }
}
$After = @(Get-PSResourceRepository | Sort-Object Name | Select-Object Name,Uri,Trusted,Priority,ApiVersion)
if (($Before | ConvertTo-Json -Depth 4 -Compress) -cne ($After | ConvertTo-Json -Depth 4 -Compress)) { throw 'Repository inventory changed' }
if (Test-Path -LiteralPath $Root) { throw 'Temporary directory not removed' }
Write-Host 'DEMO 031: PASS — repository inventory restored; temporary files removed'
