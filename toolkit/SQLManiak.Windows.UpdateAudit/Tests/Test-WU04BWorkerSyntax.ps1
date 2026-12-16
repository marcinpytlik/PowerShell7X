#Requires -Version 5.1
[CmdletBinding()]
param()

# Parser only. No dot sourcing, COM activation, CIM, remoting or provider execution.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if ($PSVersionTable.PSEdition -ne 'Desktop' -or $PSVersionTable.PSVersion -lt [version]'5.1') {
    throw 'Worker syntax check requires Windows PowerShell 5.1 Desktop.'
}
$root = Split-Path $PSScriptRoot -Parent
$files = @('InventoryCore.ps1', 'SystemState.ps1', 'RemoteCollection.ps1')
foreach ($file in $files) {
    $path = Join-Path (Join-Path $root 'Private') $file
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing worker source: $file" }
    $tokens = $null
    $errors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors)
    if ($errors.Count -ne 0) {
        $errors | Select-Object Message, ErrorId | Format-Table -AutoSize | Out-Host
        throw "Windows PowerShell 5.1 parse error: $file"
    }
}
Write-Output "WU-04B Desktop syntax: PASS ($($files.Count) worker-related sources; no execution)"
