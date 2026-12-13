#Requires -Version 7.6
Set-StrictMode -Version Latest
function Read-EvidenceJson {
    param([string]$Path)
    Get-Content -LiteralPath $Path -Raw -Encoding utf8 | ConvertFrom-Json -DateKind String
}
function Write-EvidenceJson {
    param([string]$Path,$Data)
    [IO.File]::WriteAllText($Path,($Data | ConvertTo-Json -Depth 20),[Text.UTF8Encoding]::new($false))
}
function Assert-ProfileReport {
    param($Report,$Matrix,[string]$MatrixHash,$Contract,[ValidateSet('WINPS51','PS76_WINDOWS','PS76_LINUX')][string]$ProfileId)
    if ($Report.profileId -cne $ProfileId -or $Report.evidenceKind -cne 'OBSERVED' -or $Report.records.Count -ne 188) { throw 'Unexpected evidence profile or coverage' }
    $null=Assert-ProbeEvidence -Report $Report -Matrix $Matrix -MatrixSha256 $MatrixHash -Contract $Contract
    $null=Assert-ProbeResolution -Report $Report
    if ($Report.moduleDiscoveryScope -cne 'LIST_AVAILABLE_EXPORT_METADATA' -or $Report.moduleInventory.Count -lt 1) { throw 'Missing module inventory' }
    $exports=@{}
    foreach ($module in $Report.moduleInventory) {
        if ([string]::IsNullOrWhiteSpace($module.name) -or [string]::IsNullOrWhiteSpace($module.version) -or $module.loaded -isnot [bool] -or $null -eq $module.exports) { throw 'Invalid inventory entry' }
        foreach ($command in $module.exports) {
            if ([string]::IsNullOrWhiteSpace($command.name) -or [string]::IsNullOrWhiteSpace($command.commandType)) { throw 'Invalid export entry' }
            if (-not $module.loaded) { $exports[$module.name+'|'+$module.version+'|'+$command.name+'|'+$command.commandType]=$true }
        }
    }
    foreach ($record in $Report.records) {
        foreach ($match in $record.matches) {
            if ($match.source -eq 'MODULE_EXPORT_METADATA' -and -not $exports.ContainsKey($match.moduleName+'|'+$match.moduleVersion+'|'+$match.name+'|'+$match.commandType)) { throw 'Module export evidence not in inventory' }
        }
    }
    foreach ($row in $Report.resolution) {
        if ($null -eq $row.PSObject.Properties['sessionMatchCount'] -or $null -eq $row.PSObject.Properties['applicationMatchCount']) { throw 'Missing hardened resolution counts' }
    }
    return $true
}
function Assert-ProfilePackage {
    param([string]$Directory,[ValidateSet('WINPS51','PS76_WINDOWS','PS76_LINUX')][string]$ProfileId)
    $manifest=Read-EvidenceJson (Join-Path $Directory 'evidence-manifest.json')
    if ($manifest.schemaVersion -ne 1 -or $manifest.profileId -cne $ProfileId -or $manifest.collectorCommit -notmatch '^[0-9a-f]{40}$') { throw 'Invalid package manifest' }
    $expected=@('matrix.json','contract.json','evidence.json','repeat-evidence.json','host-summary.json','discovery-summary.csv','module-summary.csv','resolution-summary.csv','validation.json')
    if ($ProfileId -eq 'PS76_LINUX') { $expected+=@('container-summary.json') }
    $seen=@{}
    if ($manifest.files.Count -ne $expected.Count) { throw 'Manifest coverage mismatch' }
    foreach ($entry in $manifest.files) {
        if ($entry.name -cnotin $expected -or $seen.ContainsKey($entry.name)) { throw 'Invalid manifest filename' }
        $seen[$entry.name]=$true
        $path=Join-Path $Directory $entry.name
        if ((Get-Item -LiteralPath $path).Length -ne $entry.bytes -or (Get-FileHash -LiteralPath $path).Hash -cne $entry.sha256) { throw "Package hash mismatch: $($entry.name)" }
    }
    if ($ProfileId -eq 'PS76_LINUX') {
        $container=Read-EvidenceJson (Join-Path $Directory 'container-summary.json')
        if ($container.imageReference -cnotmatch '^mcr\.microsoft\.com/(?:powershell|dotnet/sdk)@sha256:[0-9a-f]{64} (Join-Path $Directory 'matrix.json')
    $contract=Read-EvidenceJson (Join-Path $Directory 'contract.json')
    $hash=(Get-FileHash -LiteralPath (Join-Path $Directory 'matrix.json')).Hash
    if ($hash -cne $manifest.matrixSha256) { throw 'Manifest matrix mismatch' }
    $first=Read-EvidenceJson (Join-Path $Directory 'evidence.json')
    $second=Read-EvidenceJson (Join-Path $Directory 'repeat-evidence.json')
    $null=Assert-ProfileReport $first $matrix $hash $contract $ProfileId
    $null=Assert-ProfileReport $second $matrix $hash $contract $ProfileId
    if ($first.runId -cne $manifest.runId -or $second.runId -cne $manifest.repeatRunId -or $first.runId -eq $second.runId -or $first.upstreamCommit -cne $manifest.upstreamCommit) { throw 'Manifest run mismatch' }
    $index=@{}; foreach ($row in $first.records) { $index.Add($row.key,$row.discovery) }
    $changes=@($second.records | Where-Object { $_.discovery -cne $index[$_.key] }).Count
    $resolution=@{}; foreach ($row in $first.resolution) { $resolution.Add($row.key,($row.collision+'|'+$row.alias.state+'|'+$row.aliasComparison)) }
    $resolutionChanges=@($second.resolution | Where-Object { ($_.collision+'|'+$_.alias.state+'|'+$_.aliasComparison) -cne $resolution[$_.key] }).Count
    $v=Read-EvidenceJson (Join-Path $Directory 'validation.json')
    if ($v.discoveryChanges -ne $changes -or $v.resolutionChanges -ne $resolutionChanges -or $changes -ne 0 -or $resolutionChanges -ne 0 -or $v.status -cne 'PASS' -or $v.records -ne 188 -or $v.execution -cne 'NOT_TESTED') { throw 'Repeat stability mismatch' }
    return $true
}
function Assert-WinPS51Report {
    param($Report,$Matrix,[string]$MatrixHash,$Contract)
    Assert-ProfileReport $Report $Matrix $MatrixHash $Contract 'WINPS51'
}
function Assert-WinPS51Package {
    param([string]$Directory)
    Assert-ProfilePackage $Directory 'WINPS51'
}
Export-ModuleMember -Function Read-EvidenceJson,Write-EvidenceJson,Assert-ProfileReport,Assert-ProfilePackage,Assert-WinPS51Report,Assert-WinPS51Package
 -or $container.imageId -cnotmatch '^sha256:[0-9a-f]{64} (Join-Path $Directory 'matrix.json')
    $contract=Read-EvidenceJson (Join-Path $Directory 'contract.json')
    $hash=(Get-FileHash -LiteralPath (Join-Path $Directory 'matrix.json')).Hash
    if ($hash -cne $manifest.matrixSha256) { throw 'Manifest matrix mismatch' }
    $first=Read-EvidenceJson (Join-Path $Directory 'evidence.json')
    $second=Read-EvidenceJson (Join-Path $Directory 'repeat-evidence.json')
    $null=Assert-ProfileReport $first $matrix $hash $contract $ProfileId
    $null=Assert-ProfileReport $second $matrix $hash $contract $ProfileId
    if ($first.runId -cne $manifest.runId -or $second.runId -cne $manifest.repeatRunId -or $first.runId -eq $second.runId -or $first.upstreamCommit -cne $manifest.upstreamCommit) { throw 'Manifest run mismatch' }
    $index=@{}; foreach ($row in $first.records) { $index.Add($row.key,$row.discovery) }
    $changes=@($second.records | Where-Object { $_.discovery -cne $index[$_.key] }).Count
    $resolution=@{}; foreach ($row in $first.resolution) { $resolution.Add($row.key,($row.collision+'|'+$row.alias.state+'|'+$row.aliasComparison)) }
    $resolutionChanges=@($second.resolution | Where-Object { ($_.collision+'|'+$_.alias.state+'|'+$_.aliasComparison) -cne $resolution[$_.key] }).Count
    $v=Read-EvidenceJson (Join-Path $Directory 'validation.json')
    if ($v.discoveryChanges -ne $changes -or $v.resolutionChanges -ne $resolutionChanges -or $changes -ne 0 -or $resolutionChanges -ne 0 -or $v.status -cne 'PASS' -or $v.records -ne 188 -or $v.execution -cne 'NOT_TESTED') { throw 'Repeat stability mismatch' }
    return $true
}
function Assert-WinPS51Report {
    param($Report,$Matrix,[string]$MatrixHash,$Contract)
    Assert-ProfileReport $Report $Matrix $MatrixHash $Contract 'WINPS51'
}
function Assert-WinPS51Package {
    param([string]$Directory)
    Assert-ProfilePackage $Directory 'WINPS51'
}
Export-ModuleMember -Function Read-EvidenceJson,Write-EvidenceJson,Assert-ProfileReport,Assert-ProfilePackage,Assert-WinPS51Report,Assert-WinPS51Package
 -or $container.platform -cne 'linux/amd64' -or $container.network -cne 'none' -or $container.readOnlyInput -ne $true -or $container.readOnlyRoot -ne $true -or $container.freshContainers -ne 2 -or $container.containerIds.Count -ne 2 -or $container.containerIds[0] -ceq $container.containerIds[1]) { throw 'Invalid container evidence' }
        foreach ($id in $container.containerIds) { if ($id -cnotmatch '^[0-9a-f]{64} (Join-Path $Directory 'matrix.json')
    $contract=Read-EvidenceJson (Join-Path $Directory 'contract.json')
    $hash=(Get-FileHash -LiteralPath (Join-Path $Directory 'matrix.json')).Hash
    if ($hash -cne $manifest.matrixSha256) { throw 'Manifest matrix mismatch' }
    $first=Read-EvidenceJson (Join-Path $Directory 'evidence.json')
    $second=Read-EvidenceJson (Join-Path $Directory 'repeat-evidence.json')
    $null=Assert-ProfileReport $first $matrix $hash $contract $ProfileId
    $null=Assert-ProfileReport $second $matrix $hash $contract $ProfileId
    if ($first.runId -cne $manifest.runId -or $second.runId -cne $manifest.repeatRunId -or $first.runId -eq $second.runId -or $first.upstreamCommit -cne $manifest.upstreamCommit) { throw 'Manifest run mismatch' }
    $index=@{}; foreach ($row in $first.records) { $index.Add($row.key,$row.discovery) }
    $changes=@($second.records | Where-Object { $_.discovery -cne $index[$_.key] }).Count
    $resolution=@{}; foreach ($row in $first.resolution) { $resolution.Add($row.key,($row.collision+'|'+$row.alias.state+'|'+$row.aliasComparison)) }
    $resolutionChanges=@($second.resolution | Where-Object { ($_.collision+'|'+$_.alias.state+'|'+$_.aliasComparison) -cne $resolution[$_.key] }).Count
    $v=Read-EvidenceJson (Join-Path $Directory 'validation.json')
    if ($v.discoveryChanges -ne $changes -or $v.resolutionChanges -ne $resolutionChanges -or $changes -ne 0 -or $resolutionChanges -ne 0 -or $v.status -cne 'PASS' -or $v.records -ne 188 -or $v.execution -cne 'NOT_TESTED') { throw 'Repeat stability mismatch' }
    return $true
}
function Assert-WinPS51Report {
    param($Report,$Matrix,[string]$MatrixHash,$Contract)
    Assert-ProfileReport $Report $Matrix $MatrixHash $Contract 'WINPS51'
}
function Assert-WinPS51Package {
    param([string]$Directory)
    Assert-ProfilePackage $Directory 'WINPS51'
}
Export-ModuleMember -Function Read-EvidenceJson,Write-EvidenceJson,Assert-ProfileReport,Assert-ProfilePackage,Assert-WinPS51Report,Assert-WinPS51Package
) { throw 'Invalid container identity' } }
    }
    $matrix=Read-EvidenceJson (Join-Path $Directory 'matrix.json')
    $contract=Read-EvidenceJson (Join-Path $Directory 'contract.json')
    $hash=(Get-FileHash -LiteralPath (Join-Path $Directory 'matrix.json')).Hash
    if ($hash -cne $manifest.matrixSha256) { throw 'Manifest matrix mismatch' }
    $first=Read-EvidenceJson (Join-Path $Directory 'evidence.json')
    $second=Read-EvidenceJson (Join-Path $Directory 'repeat-evidence.json')
    $null=Assert-ProfileReport $first $matrix $hash $contract $ProfileId
    $null=Assert-ProfileReport $second $matrix $hash $contract $ProfileId
    if ($first.runId -cne $manifest.runId -or $second.runId -cne $manifest.repeatRunId -or $first.runId -eq $second.runId -or $first.upstreamCommit -cne $manifest.upstreamCommit) { throw 'Manifest run mismatch' }
    $index=@{}; foreach ($row in $first.records) { $index.Add($row.key,$row.discovery) }
    $changes=@($second.records | Where-Object { $_.discovery -cne $index[$_.key] }).Count
    $resolution=@{}; foreach ($row in $first.resolution) { $resolution.Add($row.key,($row.collision+'|'+$row.alias.state+'|'+$row.aliasComparison)) }
    $resolutionChanges=@($second.resolution | Where-Object { ($_.collision+'|'+$_.alias.state+'|'+$_.aliasComparison) -cne $resolution[$_.key] }).Count
    $v=Read-EvidenceJson (Join-Path $Directory 'validation.json')
    if ($v.discoveryChanges -ne $changes -or $v.resolutionChanges -ne $resolutionChanges -or $changes -ne 0 -or $resolutionChanges -ne 0 -or $v.status -cne 'PASS' -or $v.records -ne 188 -or $v.execution -cne 'NOT_TESTED') { throw 'Repeat stability mismatch' }
    return $true
}
function Assert-WinPS51Report {
    param($Report,$Matrix,[string]$MatrixHash,$Contract)
    Assert-ProfileReport $Report $Matrix $MatrixHash $Contract 'WINPS51'
}
function Assert-WinPS51Package {
    param([string]$Directory)
    Assert-ProfilePackage $Directory 'WINPS51'
}
Export-ModuleMember -Function Read-EvidenceJson,Write-EvidenceJson,Assert-ProfileReport,Assert-ProfilePackage,Assert-WinPS51Report,Assert-WinPS51Package
