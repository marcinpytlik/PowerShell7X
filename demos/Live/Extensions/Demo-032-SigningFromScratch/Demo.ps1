#Requires -Version 7.6
[CmdletBinding()]
param([switch]$ApproveLabSigning)
$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw 'Windows Authenticode required' }
if (-not $ApproveLabSigning) { throw 'Explicit LAB signing approval required' }
$PolicyBefore = Get-ExecutionPolicy -List | ConvertTo-Json -Compress
$Suffix = [guid]::NewGuid().ToString('N')
$Subject = "CN=SQLManiak-LAB-$Suffix"
$Certificate = $null
try {
    $Certificate = New-SelfSignedCertificate -Subject $Subject -Type CodeSigningCert -CertStoreLocation 'Cert:\CurrentUser\My' -KeyAlgorithm RSA -KeyLength 2048 -KeyExportPolicy NonExportable -HashAlgorithm SHA256 -NotAfter (Get-Date).AddDays(1)
    $Certificate | Select-Object Subject,NotBefore,NotAfter,HasPrivateKey | Format-List | Out-Host
    # Reuse the already accepted Demo 024 implementation and its chain/tamper checks.
    $Runner = Join-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) 'Invoke-Demo.ps1'
    $Report = & $Runner -Id '024' -LabCertificate $Certificate -ApproveLabSigning -PassThru
    $Report.Results | Format-List | Out-Host
    $Signing = $Report.Results[0].Signing
    if ($Report.Summary.Passed -ne 1 -or $null -eq $Signing) { throw 'Signing demonstration failed' }
    $Signing.OptionalSigning | Format-List | Out-Host
    if ($Signing.OptionalSigning.Status -ne 'PASS' -or $Signing.OptionalSigning.TamperedStatus -ne 'HashMismatch') { throw 'Signing evidence incomplete' }
}
finally {
    if ($null -ne $Certificate) {
        try {
            Remove-Item -LiteralPath "Cert:\CurrentUser\My\$($Certificate.Thumbprint)" -DeleteKey -Force
        }
        finally { $Certificate.Dispose() }
    }
}
if ($PolicyBefore -cne (Get-ExecutionPolicy -List | ConvertTo-Json -Compress)) { throw 'Execution policy changed' }
Write-Host 'DEMO 032: PASS — LAB certificate removed; execution policy unchanged'
