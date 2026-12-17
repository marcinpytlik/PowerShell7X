#Requires -Version 7.6
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$root = Split-Path $PSScriptRoot -Parent
$manifest = Join-Path $root 'SQLManiak.IBMMQ.psd1'
function Assert([bool]$Condition, [string]$Label) {
    if (-not $Condition) { throw "FAILED: $Label" }
    Write-Output "PASS: $Label"
}
function Reject([scriptblock]$Action, [string]$Pattern, [string]$Label) {
    $caught = $false
    try { & $Action | Out-Null }
    catch {
        if ($_.Exception.Message -notmatch $Pattern) { throw }
        $caught = $true
    }
    Assert $caught $Label
}
function Get-MqLoadedCount {
    @([AppDomain]::CurrentDomain.GetAssemblies() |
        Where-Object { $_.GetName().Name -ieq 'amqmdnetstd' }).Count
}

$before = Get-MqLoadedCount
Import-Module $manifest -Force
$exports = @(Get-Command -Module SQLManiak.IBMMQ | Select-Object -ExpandProperty Name | Sort-Object)
Assert (($exports -join ',') -ceq 'Connect-IBMMQ,Disconnect-IBMMQ,Get-IBMMQClientInfo,Import-IBMMQLibrary,Test-IBMMQConnection') 'explicit exports'
Assert ((Get-MqLoadedCount) -eq $before) 'module import does not load MQ'
Assert ((Test-ModuleManifest $manifest).Version -eq [version]'0.2.0') 'manifest'

$dir = Join-Path ([IO.Path]::GetTempPath()) ('sqlmaniak-mq-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($dir)
try {
    $missing = Join-Path $dir 'missing.dll'
    Reject { Get-IBMMQClientInfo -LiteralPath $missing } '.*' 'missing path'
    Reject { Get-IBMMQClientInfo -LiteralPath $dir } 'Expected a file' 'directory rejected'
    $wrongName = Join-Path $dir 'other.dll'
    Set-Content -LiteralPath $wrongName -Value 'not a DLL'
    Reject { Get-IBMMQClientInfo -LiteralPath $wrongName } 'Expected a file' 'wrong filename'
    $fake = Join-Path $dir 'amqmdnetstd.dll'
    Set-Content -LiteralPath $fake -Value 'not a managed assembly'
    Reject { Get-IBMMQClientInfo -LiteralPath $fake } 'Cannot read managed assembly identity' 'malformed DLL'
    Copy-Item -LiteralPath ([System.Management.Automation.PSObject].Assembly.Location) -Destination $fake -Force
    Reject { Get-IBMMQClientInfo -LiteralPath $fake } 'Unexpected assembly identity' 'renamed unrelated assembly'
    Reject { Import-IBMMQLibrary -LiteralPath $fake -ExpectedSHA256 ('0' * 64) } 'Unexpected assembly identity' 'import rejects unrelated DLL'
    Assert ((Get-MqLoadedCount) -eq $before) 'negative cases do not load MQ'
}
finally {
    Remove-Item -LiteralPath $dir -Recurse -Force
}
Write-Output 'IBMMQ-01 OFFLINE: PASS'
