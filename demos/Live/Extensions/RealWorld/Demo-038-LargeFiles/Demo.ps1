#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Root=Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $Root -ErrorAction Stop | Out-Null
try {
    foreach($f in @(@{Name='small.bin';Size=1024},@{Name='medium.bin';Size=4096},@{Name='large.bin';Size=8192})){
        [IO.File]::WriteAllBytes((Join-Path $Root $f.Name),[byte[]]::new($f.Size))
    }
    $Rows=@(Get-ChildItem -LiteralPath $Root -File | Sort-Object Length -Descending | Select-Object Name,Length)
    if ($Rows.Count -ne 3 -or $Rows[0].Name -ne 'large.bin' -or $Rows[0].Length -ne 8192) { throw 'File ranking failed' }
    $Rows
} finally { Remove-Item -LiteralPath $Root -Recurse -Force }
Write-Host 'DEMO 038: PASS'
