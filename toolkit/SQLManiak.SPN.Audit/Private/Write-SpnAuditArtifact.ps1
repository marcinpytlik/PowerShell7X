function Write-SpnAuditArtifact {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string] $Path,
        [Parameter(Mandatory)][AllowEmptyString()][string] $Content,
        [Parameter(Mandatory)][string] $Extension,
        [switch] $Utf8Bom
    )
    if ($Path -match '\A[\\/]{2}' -or -not [System.IO.Path]::IsPathFullyQualified($Path)) {
        throw 'Use an explicit absolute non-UNC filesystem path.'
    }
    if ($IsWindows -and $Path -notmatch '\A[A-Za-z]:[\\/][^:]*\z') {
        throw 'Use an absolute drive path without alternate data streams.'
    }
    $fullPath = [System.IO.Path]::GetFullPath($Path)
    if (-not [string]::Equals([System.IO.Path]::GetExtension($fullPath), $Extension,
            [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Expected extension $Extension."
    }
    $directory = [System.IO.DirectoryInfo]::new([System.IO.Path]::GetDirectoryName($fullPath))
    if (-not $directory.Exists) {
        throw 'Destination directory must already exist.'
    }
    if ($IsWindows -and [System.IO.DriveInfo]::new($directory.Root.FullName).DriveType -eq [System.IO.DriveType]::Network) {
        throw 'Network drive destinations are not supported.'
    }
    # Best-effort validation of the current directory chain, not a race-proof
    # filesystem sandbox. Use an operator-controlled directory and ACL.
    for ($parent = $directory; $null -ne $parent; $parent = $parent.Parent) {
        if (($parent.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw 'Linked or reparse-point destination directories are not supported.'
        }
    }
    $encoding = [System.Text.UTF8Encoding]::new([bool] $Utf8Bom)
    # CreateNew is atomic with respect to existence; never overwrite an artifact.
    $stream = [System.IO.File]::Open($fullPath, 'CreateNew', 'Write', 'None')
    try {
        $writer = [System.IO.StreamWriter]::new($stream, $encoding)
        try { $writer.Write($Content) }
        finally { $writer.Dispose() }
    }
    finally { $stream.Dispose() }

    [pscustomobject]@{
        Path = $fullPath
        SHA256 = (Get-FileHash -LiteralPath $fullPath -Algorithm SHA256 -ErrorAction Stop).Hash
    }
}
