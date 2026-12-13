#Requires -Version 7.0
[CmdletBinding()]
param([Parameter(Mandatory)][string]$UpstreamPath, [string]$OutputPath)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'Private/FileSystemPath.psm1') -ErrorAction Stop
Import-Module (Join-Path $PSScriptRoot 'Private/GitBlobReader.psm1') -ErrorAction Stop
if (-not $OutputPath) { $OutputPath = Join-Path $root 'artifacts/phase-01c1b/command-inventory.json' }
$OutputPath = Resolve-InventoryPath $OutputPath
$UpstreamPath = Resolve-InventoryPath $UpstreamPath
$m = Get-Content -LiteralPath (Join-Path $root 'docs/audit/upstream-inventory.json') -Raw | ConvertFrom-Json
$tree = git -C $UpstreamPath rev-parse "$($m.upstream.commit)^{tree}"
if ($LASTEXITCODE -ne 0 -or $tree -cne $m.upstream.tree) { throw 'Upstream baseline mismatch' }
$moduleMap = @{
    'Get-WmiObject'='Microsoft.PowerShell.Management'; 'Invoke-WmiMethod'='Microsoft.PowerShell.Management'
    'Get-EventLog'='Microsoft.PowerShell.Management'; 'Get-WinEvent'='Microsoft.PowerShell.Diagnostics'
    'Register-ScheduledJob'='PSScheduledJob'; 'New-ScheduledJobOption'='PSScheduledJob'; 'New-JobTrigger'='PSScheduledJob'
    'Get-ScheduledJob'='PSScheduledJob'; 'Get-CimInstance'='CimCmdlets'; 'Get-CimClass'='CimCmdlets'
    'Invoke-CimMethod'='CimCmdlets'; 'New-CimSession'='CimCmdlets'; 'Remove-CimSession'='CimCmdlets'
    'Get-ADUser'='ActiveDirectory'; 'Set-ADUser'='ActiveDirectory'; 'New-ADUser'='ActiveDirectory'
    'Connect-AzAccount'='Az.Accounts'; 'New-AzVM'='Az.Compute'; 'Remove-AzResourceGroup'='Az.Resources'
    'Connect-MgGraph'='Microsoft.Graph.Authentication'; 'Connect-ExchangeOnline'='ExchangeOnlineManagement'
    'Connect-SPOService'='Microsoft.Online.SharePoint.PowerShell'; 'Connect-MicrosoftTeams'='MicrosoftTeams'
}
$hits = [System.Collections.Generic.List[object]]::new()
$coverage = [System.Collections.Generic.List[object]]::new()
function Add-Hit([string]$Name,[string]$Method,[int]$Line,$Source) {
    if ([string]::IsNullOrWhiteSpace($Name)) { return }
    # Keep identifiers only, never paths, arbitrary strings or arguments.
    if ($Name -notin @('?','%') -and $Name -notmatch '^(?:[\w.-]+\\)?[\w][\w.-]*$') { return }
    $parts = $Name -split '\\', 2
    $hint = $null
    $hintSource = 'UNKNOWN'
    if ($parts.Count -eq 2) { $hint = $parts[0]; $hintSource = 'QUALIFIED_NAME' }
    elseif ($moduleMap.ContainsKey($Name)) { $hint = $moduleMap[$Name]; $hintSource = 'CURATED_HYPOTHESIS' }
    $hits.Add([pscustomobject]@{name=$Name; method=$Method; line=$Line; path=$Source.path; blobSha=$Source.blobSha; moduleHint=$hint; hintSource=$hintSource; runtime='NOT_TESTED'})
}
function Read-Ast([string]$Text,[int]$Offset,$Source,$Counters) {
    $tokens = $null; $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseInput($Text,[ref]$tokens,[ref]$errors)
    $Counters.errors += @($errors).Count
    foreach ($node in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.CommandAst]},$true)) {
        $name = $node.GetCommandName()
        if ($null -eq $name) { $Counters.dynamic++; continue }
        Add-Hit $name 'AST' ($Offset + $node.Extent.StartLineNumber) $Source
    }
}
foreach ($source in $m.files | Where-Object kind -In @('lab','answer-key','demo-asset','lab-asset')) {
    $object = "$($m.upstream.commit):$($source.path)"
    $hash = git -C $UpstreamPath rev-parse $object
    if ($LASTEXITCODE -ne 0 -or $hash -cne $source.blobSha) { throw "Blob mismatch: $($source.path)" }
    $c = @{errors=0;dynamic=0}
    $before = $hits.Count
    $mode = 'DATA'
    $encoding = $null; $overrideApplied = $false
    if ($source.path -match '\.(md|txt|ps1)$') {
        $decoded = Read-GitBlobText -RepositoryPath $UpstreamPath -BlobSha $hash -SourcePath $source.path
    $text = $decoded.text
        $lines = @($text -split '\r\n|\n|\r')
        $mode = 'TEXT'
        $encoding = $decoded.encoding; $overrideApplied = $decoded.overrideApplied
        for ($i=0; $i -lt $lines.Count; $i++) {
            foreach ($match in [regex]::Matches($lines[$i], '(?i)\b[A-Z][A-Z0-9]*-[A-Z][A-Z0-9]+\b')) {
                Add-Hit $match.Value 'LEXICAL' ($i+1) $source
            }
        }
        if ($source.path -match '\.md$') {
            $inside = $false; $selected = $false; $offset = 0
            $buffer = [System.Collections.Generic.List[string]]::new()
            for ($i=0; $i -lt $lines.Count; $i++) {
                if ($lines[$i] -match '^\s*```\s*(\w*)\s*$') {
                    if ($inside) {
                        if ($selected) { Read-Ast ($buffer -join "`n") $offset $source $c }
                        $inside = $false; $buffer.Clear()
                    } else {
                        $inside = $true; $selected = $Matches[1] -in @('','ps','ps1','powershell'); $offset = $i+1
                    }
                } elseif ($inside -and $selected) { $buffer.Add($lines[$i]) }
            }
            if ($inside -and $selected) { Read-Ast ($buffer -join "`n") $offset $source $c }
        } else { Read-Ast ($lines -join "`n") 0 $source $c }
    }
    $coverage.Add([pscustomobject]@{path=$source.path;blobSha=$hash;mode=$mode;encoding=$encoding;overrideApplied=$overrideApplied;hits=$hits.Count-$before;parserErrors=$c.errors;dynamicCalls=$c.dynamic})
}
$unique = @($hits | Sort-Object -Property path,line,method,name -Unique)
$result = [ordered]@{schemaVersion=1;reader='EXPLICIT_ENCODING_V2';upstreamCommit=$m.upstream.commit;coverage=@($coverage.ToArray());occurrences=$unique}
$directory = Split-Path -Parent ([IO.Path]::GetFullPath($OutputPath))
$null = New-Item -ItemType Directory -Path $directory -Force
$result | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $OutputPath -Encoding utf8
Write-Host "COMMAND INVENTORY — $($coverage.Count) sources, $($unique.Count) candidates; runtime NOT_TESTED."
Write-Host "Report: $OutputPath"
