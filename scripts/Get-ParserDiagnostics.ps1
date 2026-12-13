#Requires -Version 7.0
[CmdletBinding()]
param([Parameter(Mandatory)][string]$UpstreamPath, [string]$OutputPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/FileSystemPath.psm1') -ErrorAction Stop
Import-Module (Join-Path $PSScriptRoot 'Private/GitBlobReader.psm1') -ErrorAction Stop
if (-not $OutputPath) { $OutputPath = Join-Path $root 'artifacts/phase-01c1b/parser-diagnostics.json' }
$OutputPath = Resolve-InventoryPath $OutputPath
$UpstreamPath = Resolve-InventoryPath $UpstreamPath
$m = Get-Content -LiteralPath (Join-Path $root 'docs/audit/upstream-inventory.json') -Raw | ConvertFrom-Json
$tree = git -C $UpstreamPath rev-parse "$($m.upstream.commit)^{tree}"
if ($LASTEXITCODE -ne 0 -or $tree -cne $m.upstream.tree) { throw 'Upstream baseline mismatch' }
$diagnostics = [System.Collections.Generic.List[object]]::new()
$encodings = [System.Collections.Generic.List[object]]::new()
function Read-Ast([string]$Text,[int]$Offset,$Source) {
    $tokens = $null; $errors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseInput($Text,[ref]$tokens,[ref]$errors)
    foreach ($e in $errors) {
        $diagnostics.Add([pscustomobject]@{
            path=$Source.path; blobSha=$Source.blobSha
            line=$Offset+$e.Extent.StartLineNumber; column=$e.Extent.StartColumnNumber
            endLine=$Offset+$e.Extent.EndLineNumber; endColumn=$e.Extent.EndColumnNumber
            errorId=$e.ErrorId; incompleteInput=$e.IncompleteInput
            classification=if ($Source.path -ceq 'Instructions/Labs/LAB_AK_09_Azure_resource_management_with_PowerShell.md' -and ($Offset+$e.Extent.StartLineNumber) -eq 156 -and $e.ErrorId -ceq 'RedirectionNotSupported') {'DOCUMENTATION_PLACEHOLDER'} else {'REVIEW_REQUIRED'}
        })
    }
}
foreach ($source in $m.files | Where-Object kind -In @('lab','answer-key','demo-asset','lab-asset')) {
    if ($source.path -notmatch '\.(md|txt|ps1)$') { continue }
    $hash = git -C $UpstreamPath rev-parse "$($m.upstream.commit):$($source.path)"
    if ($LASTEXITCODE -ne 0 -or $hash -cne $source.blobSha) { throw "Blob mismatch: $($source.path)" }
    $decoded = Read-GitBlobText -RepositoryPath $UpstreamPath -BlobSha $hash -SourcePath $source.path
    $text = $decoded.text
    $encodings.Add([pscustomobject]@{path=$source.path;blobSha=$hash;encoding=$decoded.encoding;overrideApplied=$decoded.overrideApplied})
    $lines = @($text -split '\r\n|\n|\r')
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
$result = [ordered]@{schemaVersion=1;reader='EXPLICIT_ENCODING_V2';upstreamCommit=$m.upstream.commit;encodings=@($encodings.ToArray());diagnostics=@($diagnostics.ToArray())}
$null = New-Item -ItemType Directory -Path (Split-Path -Parent ([IO.Path]::GetFullPath($OutputPath))) -Force
$result | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $OutputPath -Encoding utf8
Write-Host "PARSER DIAGNOSTICS — $($diagnostics.Count) errors; see classification per record."
