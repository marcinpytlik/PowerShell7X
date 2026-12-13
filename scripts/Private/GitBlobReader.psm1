#Requires -Version 7.0
Import-Module (Join-Path $PSScriptRoot 'FileSystemPath.psm1') -ErrorAction Stop
function Read-GitBlobText {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$RepositoryPath,
          [Parameter(Mandatory)][ValidatePattern('^[0-9a-f]{40}$')][string]$BlobSha, [string]$SourcePath)
    $ErrorActionPreference = 'Stop'
    $policy = Get-Content -LiteralPath (Join-Path $PSScriptRoot '../../docs/audit/upstream-encoding-overrides.json') -Raw | ConvertFrom-Json
    $matches = @($policy.overrides | Where-Object blobSha -CEQ $BlobSha)
    if ($matches.Count -gt 1) { throw 'Duplicate encoding override' }
    $override = if ($matches.Count -eq 1) { $matches[0] } else { $null }
    if ($null -ne $override -and ($override.path -cne $SourcePath -or $override.encoding -cne 'windows-1252')) { throw "Encoding override mismatch: $BlobSha" }
    if ($null -eq $override -and $SourcePath -and @($policy.overrides | Where-Object path -CEQ $SourcePath).Count -gt 0) { throw "Encoding override SHA mismatch: $SourcePath" }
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
        $data = $bytes.ToArray()
        $encodingName = 'utf-8'
        $decoder = [Text.UTF8Encoding]::new($false,$true)
        if ($null -ne $override) {
            if ($data.Length -ne $override.byteCount) { throw "Encoding override size mismatch: $BlobSha" }
            [Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance)
            $decoder = [Text.Encoding]::GetEncoding(1252,[Text.EncoderFallback]::ExceptionFallback,[Text.DecoderFallback]::ExceptionFallback)
            $encodingName = 'windows-1252'
        }
        try { $text = $decoder.GetString($data) }
        catch [System.Text.DecoderFallbackException] { throw "Invalid UTF-8 blob: $BlobSha" }
        if ([Convert]::ToHexString($decoder.GetBytes($text)) -cne [Convert]::ToHexString($data)) { throw "Encoding round-trip failed: $BlobSha" }
        $bom = $encodingName -eq 'utf-8' -and $text.StartsWith([string][char]0xFEFF,[StringComparison]::Ordinal)
        if ($bom) { $text = $text.Substring(1) }
        return [pscustomobject]@{text=$text;encoding=$encodingName;overrideApplied=($null -ne $override);byteCount=$data.Length;bom=$bom}
    } finally {
        $bytes.Dispose()
        $process.Dispose()
    }
}
Export-ModuleMember -Function Read-GitBlobText
