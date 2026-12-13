#Requires -Version 7.0
[CmdletBinding()]
param([Parameter(Mandatory)][string]$UpstreamPath, [string]$OutputPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $OutputPath) { $OutputPath = Join-Path $root 'artifacts/phase-01c1a/parser-diagnostics.json' }
$m = Get-Content -LiteralPath (Join-Path $root 'docs/audit/upstream-inventory.json') -Raw | ConvertFrom-Json
$tree = git -C $UpstreamPath rev-parse "$($m.upstream.commit)^{tree}"
if ($LASTEXITCODE -ne 0 -or $tree -cne $m.upstream.tree) { throw 'Upstream baseline mismatch' }
$diagnostics = [System.Collections.Generic.List[object]]::new()
function Read-Ast([string]$Text,[int]$Offset,$Source) {
    $tokens = $null; $errors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseInput($Text,[ref]$tokens,[ref]$errors)
    foreach ($e in $errors) {
        $diagnostics.Add([pscustomobject]@{
            path=$Source.path; blobSha=$Source.blobSha
            line=$Offset+$e.Extent.StartLineNumber; column=$e.Extent.StartColumnNumber
            endLine=$Offset+$e.Extent.EndLineNumber; endColumn=$e.Extent.EndColumnNumber
            errorId=$e.ErrorId; incompleteInput=$e.IncompleteInput
            classification='REVIEW_REQUIRED'
        })
    }
}
foreach ($source in $m.files | Where-Object kind -In @('lab','answer-key','demo-asset','lab-asset')) {
    if ($source.path -notmatch '\.(md|txt|ps1)$') { continue }
    $hash = git -C $UpstreamPath rev-parse "$($m.upstream.commit):$($source.path)"
    if ($LASTEXITCODE -ne 0 -or $hash -cne $source.blobSha) { throw "Blob mismatch: $($source.path)" }
    $lines = @(git -C $UpstreamPath cat-file blob $hash)
    if ($LASTEXITCODE -ne 0) { throw "Cannot read: $($source.path)" }
    if ($source.path -match '\.md$') {
        $inside = $false; $selected = $false; $offset = 0
        $buffer = [System.Collections.Generic.List[string]]::new()
        for ($i=0; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -match '^\s*```\s*(\w*)\s*$') {
                if ($inside) {
                    if ($selected) { Read-Ast ($buffer -join "`n") $offset $source }
                    $inside = $false; $buffer.Clear()
                } else {
                    $inside = $true; $selected = $Matches[1] -in @('','ps','ps1','powershell'); $offset = $i+1
                }
            } elseif ($inside -and $selected) { $buffer.Add($lines[$i]) }
        }
        if ($inside -and $selected) { Read-Ast ($buffer -join "`n") $offset $source }
    } else { Read-Ast ($lines -join "`n") 0 $source }
}
$result = [ordered]@{schemaVersion=1;upstreamCommit=$m.upstream.commit;diagnostics=@($diagnostics.ToArray())}
$null = New-Item -ItemType Directory -Path (Split-Path -Parent ([IO.Path]::GetFullPath($OutputPath))) -Force
$result | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $OutputPath -Encoding utf8
Write-Host "PARSER DIAGNOSTICS — $($diagnostics.Count) errors; classification REVIEW_REQUIRED."
