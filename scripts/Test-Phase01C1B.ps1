#Requires -Version 7.0
[CmdletBinding()]
param([Parameter(Mandatory)][string]$UpstreamPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$UpstreamPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($UpstreamPath)
Import-Module (Join-Path $PSScriptRoot 'Private/GitBlobReader.psm1') -ErrorAction Stop
$original = [Console]::OutputEncoding
$temp = Join-Path ([IO.Path]::GetTempPath()) ('PowerShell7X-' + [guid]::NewGuid())
$null = New-Item -ItemType Directory -Path $temp
try {
    Push-Location $temp
    try {
        [Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance)
        $reference = $null
        foreach ($cp in @(437,852,65001)) {
            [Console]::OutputEncoding = [Text.Encoding]::GetEncoding($cp)
            $relativeRaw = "cp$cp/raw.json"
            $relativeDiag = "cp$cp/diag.json"
            & (Join-Path $PSScriptRoot 'New-CommandInventory.ps1') -UpstreamPath $UpstreamPath -OutputPath $relativeRaw
            & (Join-Path $PSScriptRoot 'Get-ParserDiagnostics.ps1') -UpstreamPath $UpstreamPath -OutputPath $relativeDiag
            $a = Get-Content -LiteralPath $relativeRaw -Raw | ConvertFrom-Json
            $d = Get-Content -LiteralPath $relativeDiag -Raw | ConvertFrom-Json
            if ($a.reader -cne 'EXPLICIT_ENCODING_V2' -or $a.coverage.Count -ne 93 -or $d.diagnostics.Count -ne 1 -or $d.diagnostics[0].classification -cne 'DOCUMENTATION_PLACEHOLDER' -or $d.diagnostics[0].line -ne 156 -or $d.diagnostics[0].errorId -cne 'RedirectionNotSupported') { throw "Unexpected coverage or diagnostics for CP$cp" }
            if (($a.coverage | Measure-Object parserErrors -Sum).Sum -ne 1) { throw 'Parser totals mismatch' }
            $legacy = @($a.coverage | Where-Object overrideApplied)
            if ($legacy.Count -ne 2 -or @($legacy | Where-Object encoding -CNE 'windows-1252').Count -ne 0) { throw 'Expected two explicit CP1252 overrides' }
            $policy = Get-Content -LiteralPath (Join-Path $root 'docs/audit/upstream-encoding-overrides.json') -Raw | ConvertFrom-Json
            foreach ($entry in $policy.overrides) {
                $row = @($legacy | Where-Object blobSha -CEQ $entry.blobSha)
                if ($row.Count -ne 1 -or $row[0].path -cne $entry.path -or $row[0].parserErrors -ne 0) { throw 'Override coverage mismatch' }
            }
            $signature = (Get-FileHash -LiteralPath $relativeRaw).Hash + ':' + (Get-FileHash -LiteralPath $relativeDiag).Hash
            if ($null -eq $reference) { $reference = $signature } elseif ($reference -cne $signature) { throw "Encoding dependence for CP$cp" }
            Write-Host "CP$cp PASS — identical reports; 1 documentation placeholder."
        }
        & (Join-Path $PSScriptRoot 'New-NormalizedCommandInventory.ps1') -InputPath 'cp65001/raw.json' -OutputPath 'normalized/result.json'
        & (Join-Path $PSScriptRoot 'Test-Phase01C1A.ps1') -UpstreamPath $UpstreamPath -InputPath (Join-Path $temp 'cp65001/raw.json')
        # Temporary local Git object database, no network, no upstream mutation.
        $fixture = Join-Path $temp 'fixture'
        git init -q $fixture
        if ($LASTEXITCODE -ne 0) { throw 'Fixture git init failed' }
        $bad = Join-Path $temp 'bad.bin'
        [IO.File]::WriteAllBytes($bad,[byte[]]@(0xC3,0x28))
        $sha = git -C $fixture hash-object -w -- $bad
        if ($LASTEXITCODE -ne 0) { throw 'Fixture hash-object failed' }
        $rejected = $false
        try { $null = Read-GitBlobText -RepositoryPath $fixture -BlobSha $sha }
        catch { if ($_.Exception.Message -like 'Invalid UTF-8 blob:*') { $rejected = $true } else { throw } }
        if (-not $rejected) { throw 'Invalid UTF-8 was accepted' }
        Write-Host 'Invalid UTF-8 rejection PASS'
        $good = Join-Path $temp 'good.txt'
        [IO.File]::WriteAllBytes($good,[byte[]]@(0xEF,0xBB,0xBF,0xE2,0x80,0x93))
        $goodSha = git -C $fixture hash-object -w -- $good
        if ($LASTEXITCODE -ne 0) { throw 'Fixture hash-object failed' }
        $decoded = Read-GitBlobText -RepositoryPath $fixture -BlobSha $goodSha
        if (-not $decoded.bom -or $decoded.text -cne [string][char]0x2013 -or $decoded.overrideApplied) { throw 'UTF-8 BOM fixture failed' }
        $rejected = $false
        try { $null = Read-GitBlobText -RepositoryPath $fixture -BlobSha $goodSha -SourcePath $policy.overrides[0].path }
        catch { if ($_.Exception.Message -like 'Encoding override SHA mismatch:*') { $rejected = $true } else { throw } }
        if (-not $rejected) { throw 'Changed override SHA accepted' }
        Write-Host 'UTF-8 BOM and changed SHA rejection PASS'
    } finally { Pop-Location }
} finally {
    [Console]::OutputEncoding = $original
    Remove-Item -LiteralPath $temp -Recurse -Force
}
Write-Host 'PHASE 01C.1b PASS — encoding independence, relative paths, strict UTF-8, normalization regression; runtime NOT_TESTED.'
