#Requires -Version 7.6
<#
.SYNOPSIS
    Pokaż szyfrowanie DPAPI na Windows przy użyciu fikcyjnego sekretu; nie ujawniaj tekstu jawnego.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$lab = Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-' + [guid]::NewGuid())
[void](New-Item -ItemType Directory -Path $lab)
try {
    if (-not $IsWindows) { throw 'Windows DPAPI required' }
    $secret=ConvertTo-SecureString 'lab-only-not-a-real-password' -AsPlainText -Force
    $file=Join-Path $lab 'secret.txt'
    try {
        $secret | ConvertFrom-SecureString | Set-Content -LiteralPath $file
        $restored=Get-Content -LiteralPath $file | ConvertTo-SecureString
        try { [pscustomobject]@{ RoundtripLengthMatches=($restored.Length -eq $secret.Length); Scope='Windows user/machine DPAPI' } }
        finally { $restored.Dispose() }
    } finally { $secret.Dispose() }
} finally {
    Remove-Item -LiteralPath $lab -Recurse -Force
}
