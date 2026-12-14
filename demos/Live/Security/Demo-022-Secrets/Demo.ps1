#Requires -Version 7.6
[CmdletBinding()]
param([switch]$PassThru)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not $IsWindows) { throw 'Windows DPAPI required' }

# Compare UTF-16 code units without creating a managed plaintext string.
function Test-LabSecureStringEqual {
    param([Security.SecureString]$Left, [Security.SecureString]$Right)
    if ($Left.Length -ne $Right.Length) { return $false }
    $A = [IntPtr]::Zero
    $B = [IntPtr]::Zero
    try {
        $A = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Left)
        $B = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Right)
        $Diff = 0
        for ($I = 0; $I -lt $Left.Length; $I++) {
            $Diff = $Diff -bor (
                [Runtime.InteropServices.Marshal]::ReadInt16($A, 2 * $I) -bxor
                [Runtime.InteropServices.Marshal]::ReadInt16($B, 2 * $I)
            )
        }
        return ($Diff -eq 0)
    }
    finally {
        if ($A -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($A) }
        if ($B -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($B) }
    }
}

$Lab = Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-' + [guid]::NewGuid())
[void](New-Item -ItemType Directory -Path $Lab)
$Secret = $null
$Different = $null
$Restored = $null
try {
    # Deliberately fake fixtures of equal length.
    $Secret = ConvertTo-SecureString 'lab-only-A' -AsPlainText -Force
    $Different = ConvertTo-SecureString 'lab-only-B' -AsPlainText -Force
    $File = Join-Path $Lab 'secret.txt'
    $Secret | ConvertFrom-SecureString | Set-Content -LiteralPath $File
    $Restored = Get-Content -LiteralPath $File | ConvertTo-SecureString
    $Report = [pscustomobject]@{
        RoundtripLengthMatches = ($Secret.Length -eq $Restored.Length)
        RoundtripContentMatches = (Test-LabSecureStringEqual $Secret $Restored)
        SameLengthDifferentContentRejected = (-not (Test-LabSecureStringEqual $Secret $Different))
        Scope = 'Windows DPAPI current user'
    }
    if (-not $Report.RoundtripContentMatches -or -not $Report.SameLengthDifferentContentRejected) {
        throw 'Secure string comparison failed'
    }
}
finally {
    if ($null -ne $Restored) { $Restored.Dispose() }
    if ($null -ne $Different) { $Different.Dispose() }
    if ($null -ne $Secret) { $Secret.Dispose() }
    Remove-Item -LiteralPath $Lab -Recurse -Force
}
if ($PassThru) { return $Report }
$Report | Format-List | Out-Host
