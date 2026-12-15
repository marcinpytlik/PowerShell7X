#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Root=Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $Root | Out-Null
try {
    $Source=Join-Path $Root Source; $Backup=Join-Path $Root Backup; $Restore=Join-Path $Root Restore
    New-Item -ItemType Directory -Path $Source,$Backup,$Restore | Out-Null
    Set-Content -LiteralPath (Join-Path $Source app.json) -Value '{"Port":8080}' -Encoding utf8
    Set-Content -LiteralPath (Join-Path $Source settings.ini) -Value 'Mode=Lab' -Encoding utf8
    $Manifest=@(foreach($f in Get-ChildItem -LiteralPath $Source -File){
        Copy-Item -LiteralPath $f.FullName -Destination $Backup
        [pscustomobject]@{Name=$f.Name;SHA256=(Get-FileHash -LiteralPath $f.FullName).Hash}
    })
    $Manifest | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $Backup manifest.json) -Encoding utf8
    $Read=@(Get-Content -LiteralPath (Join-Path $Backup manifest.json) -Raw | ConvertFrom-Json)
    $Verified=0
    foreach($m in $Read){
        $p=Join-Path $Backup $m.Name
        if ((Get-FileHash -LiteralPath $p).Hash -ne $m.SHA256) { throw 'Backup mismatch' }
        Copy-Item -LiteralPath $p -Destination $Restore
        if ((Get-FileHash -LiteralPath (Join-Path $Restore $m.Name)).Hash -ne $m.SHA256) { throw 'Restore mismatch' }
        $Verified++
    }
    Add-Content -LiteralPath (Join-Path $Backup $Read[0].Name) -Value 'tampered'
    $Detected=(Get-FileHash -LiteralPath (Join-Path $Backup $Read[0].Name)).Hash -ne $Read[0].SHA256
    if ($Verified -ne 2 -or -not $Detected) { throw 'Backup assertion failed' }
    [pscustomobject]@{Files=$Read.Count;RestoredAndVerified=$Verified;TamperDetected=$Detected}
} finally { Remove-Item -LiteralPath $Root -Recurse -Force }
Write-Host 'DEMO 040: PASS'
