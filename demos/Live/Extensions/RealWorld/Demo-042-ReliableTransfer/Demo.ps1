#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Root=Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $Root | Out-Null
try {
    $Source=Join-Path $Root 'source.txt';$Stage=Join-Path $Root 'stage.tmp';$Final=Join-Path $Root 'final.txt'
    Set-Content -LiteralPath $Source -Value 'LAB payload' -Encoding utf8
    $Hash=(Get-FileHash -LiteralPath $Source).Hash
    Copy-Item -LiteralPath $Source -Destination $Stage
    Add-Content -LiteralPath $Stage -Value 'corruption'
    $Rejected=(Get-FileHash -LiteralPath $Stage).Hash -ne $Hash
    if (-not $Rejected -or (Test-Path -LiteralPath $Final)) { throw 'Corruption guard failed' }
    Remove-Item -LiteralPath $Stage
    Copy-Item -LiteralPath $Source -Destination $Stage
    if ((Get-FileHash -LiteralPath $Stage).Hash -ne $Hash) { throw 'Transfer mismatch' }
    Move-Item -LiteralPath $Stage -Destination $Final
    $Verified=(Get-FileHash -LiteralPath $Final).Hash -eq $Hash
    if (-not $Verified) { throw 'Final verification failed' }
    [pscustomobject]@{TransferVerified=$Verified;CorruptionRejected=$Rejected;FinalExists=(Test-Path -LiteralPath $Final)}
} finally { Remove-Item -LiteralPath $Root -Recurse -Force }
Write-Host 'DEMO 042: PASS'
