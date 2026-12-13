#Requires -Version 7.0
Import-Module (Join-Path $PSScriptRoot 'FileSystemPath.psm1') -ErrorAction Stop
function Read-GitBlobUtf8 {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$RepositoryPath,
          [Parameter(Mandatory)][ValidatePattern('^[0-9a-f]{40}$')][string]$BlobSha)
    $ErrorActionPreference = 'Stop'
    $info = [System.Diagnostics.ProcessStartInfo]::new()
    $info.FileName = (Get-Command git -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
    $info.UseShellExecute = $false
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    foreach ($arg in @('-C',(Resolve-InventoryPath $RepositoryPath),'cat-file','blob',$BlobSha)) {
        $info.ArgumentList.Add($arg)
    }
    $process = [System.Diagnostics.Process]::new()
    $process.StartInfo = $info
    $bytes = [IO.MemoryStream]::new()
    try {
        if (-not $process.Start()) { throw 'Git process did not start' }
        $stderr = $process.StandardError.ReadToEndAsync()
        $process.StandardOutput.BaseStream.CopyTo($bytes)
        $process.WaitForExit()
        $null = $stderr.GetAwaiter().GetResult()
        if ($process.ExitCode -ne 0) { throw "Git cat-file failed for $BlobSha (exit $($process.ExitCode))" }
        $decoder = [Text.UTF8Encoding]::new($false,$true)
        try { $text = $decoder.GetString($bytes.ToArray()) }
        catch [System.Text.DecoderFallbackException] { throw "Invalid UTF-8 blob: $BlobSha" }
        if ($text.StartsWith([string][char]0xFEFF,[StringComparison]::Ordinal)) { $text = $text.Substring(1) }
        return $text
    } finally {
        $bytes.Dispose()
        $process.Dispose()
    }
}
Export-ModuleMember -Function Read-GitBlobUtf8
