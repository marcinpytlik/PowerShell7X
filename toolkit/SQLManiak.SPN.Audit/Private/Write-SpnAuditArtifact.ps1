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
    $fullPath = [System.IO.Path]::GetFullPath($Path)
    if (-not [string]::Equals([System.IO.Path]::GetExtension($fullPath), $Extension,
            [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Expected extension $Extension."
    }
    if (-not [System.IO.Directory]::Exists([System.IO.Path]::GetDirectoryName($fullPath))) {
        throw 'Destination directory must already exist.'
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
