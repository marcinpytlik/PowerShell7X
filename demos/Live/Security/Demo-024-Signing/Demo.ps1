#Requires -Version 7.6
[CmdletBinding()]
param(
    [System.Security.Cryptography.X509Certificates.X509Certificate2]$LabCertificate,
    [switch]$PassThru
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not $IsWindows) { throw 'Windows Authenticode required' }
$Lab = Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-' + [guid]::NewGuid())
[void](New-Item -ItemType Directory -Path $Lab)
try {
    $File = Join-Path $Lab 'sample.ps1'
    Set-Content -LiteralPath $File -Value 'Write-Output 42'
    $Unsigned = Get-AuthenticodeSignature -LiteralPath $File
    $Runtime = Get-AuthenticodeSignature -LiteralPath (Join-Path $PSHOME 'pwsh.exe')
    if ([string]$Unsigned.Status -ne 'NotSigned') { throw 'Expected unsigned fixture' }
    $Optional = [pscustomobject]@{ Status = 'SKIP'; SignedStatus = $null; TamperedStatus = $null; HashChanged = $null }
    if ($null -ne $LabCertificate) {
        if (-not $LabCertificate.HasPrivateKey) { throw 'Lab certificate requires private key' }
        $Now = Get-Date
        if ($LabCertificate.NotBefore -gt $Now -or $LabCertificate.NotAfter -le $Now) { throw 'Lab certificate is outside its validity period' }
        $Eku = @($LabCertificate.Extensions | Where-Object { $_ -is [Security.Cryptography.X509Certificates.X509EnhancedKeyUsageExtension] } | ForEach-Object { $_.EnhancedKeyUsages } | ForEach-Object { $_.Value })
        if ('1.3.6.1.5.5.7.3.3' -notin $Eku) { throw 'Explicit code-signing EKU required' }
        $Signed = Set-AuthenticodeSignature -LiteralPath $File -Certificate $LabCertificate -HashAlgorithm SHA256
        $Before = Get-AuthenticodeSignature -LiteralPath $File
        if ($null -eq $Before.SignerCertificate -or $Before.SignerCertificate.Thumbprint -ne $LabCertificate.Thumbprint) { throw 'Signature not created with requested certificate' }
        if ([string]$Before.Status -notin @('Valid','NotTrusted')) { throw "Unexpected signature status: $($Before.Status)" }
        $BeforeHash = (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash
        # Change only the script body, preserving the signature block.
        $Text = Get-Content -LiteralPath $File -Raw
        if (-not $Text.Contains('Write-Output 42')) { throw 'Fixture body missing' }
        Set-Content -LiteralPath $File -Value ($Text.Replace('Write-Output 42','Write-Output 43')) -NoNewline
        $After = Get-AuthenticodeSignature -LiteralPath $File
        $AfterHash = (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash
        if ([string]$After.Status -ne 'HashMismatch' -or $BeforeHash -eq $AfterHash) { throw "Tamper validation failed: $($After.Status)" }
        $Optional = [pscustomobject]@{ Status = 'PASS'; SignedStatus = [string]$Before.Status; TamperedStatus = [string]$After.Status; HashChanged = $true }
    }
    $Report = [pscustomobject]@{ UnsignedStatus = [string]$Unsigned.Status; RuntimeStatus = [string]$Runtime.Status; OptionalSigning = $Optional }
}
finally { Remove-Item -LiteralPath $Lab -Recurse -Force }
if ($PassThru) { return $Report }
$Report | Select-Object UnsignedStatus,RuntimeStatus | Format-List | Out-Host
$Report.OptionalSigning | Format-List | Out-Host
