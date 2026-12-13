#Requires -Version 5.1
Set-StrictMode -Version Latest
function Assert-ProbeFields {
    param($Object,[string[]]$Fields,[string]$Context)
    if ($null -eq $Object) { throw "Missing object: $Context" }
    foreach ($field in $Fields) {
        if ($null -eq $Object.PSObject.Properties[$field]) { throw "Missing field: $Context.$field" }
    }
}
function Assert-ProbeEvidence {
    [CmdletBinding()]
    param([Parameter(Mandatory)]$Report,[Parameter(Mandatory)]$Matrix,[Parameter(Mandatory)][string]$MatrixSha256,[Parameter(Mandatory)]$Contract,[switch]$AllowSynthetic)
    $ErrorActionPreference = 'Stop'
    Assert-ProbeFields $Report $Contract.requiredReportFields 'report'
    if ($Report.schemaVersion -ne 1 -or $Report.mode -cne 'DISCOVERY_ONLY') { throw 'Unsupported evidence contract' }
    if ($Report.evidenceKind -cnotin @('OBSERVED','SYNTHETIC')) { throw 'Invalid evidence kind' }
    if ($Report.evidenceKind -ceq 'SYNTHETIC' -and -not $AllowSynthetic) { throw 'Synthetic evidence is not runtime evidence' }
    $guid = [guid]::Empty
    if (-not [guid]::TryParse([string]$Report.runId,[ref]$guid) -or $guid -eq [guid]::Empty) { throw 'Invalid run ID' }
    $stamp = [DateTimeOffset]::MinValue
    if ([string]$Report.capturedUtc -notmatch 'Z$' -or -not [DateTimeOffset]::TryParse([string]$Report.capturedUtc,[ref]$stamp) -or $stamp.Offset -ne [TimeSpan]::Zero) { throw 'Invalid UTC timestamp' }
    if ($Report.upstreamCommit -cne $Matrix.upstreamCommit -or $MatrixSha256 -notmatch '^[0-9a-fA-F]{64}$' -or $Report.matrixSha256 -cne $MatrixSha256) { throw 'Matrix identity mismatch' }
    $profiles = @($Contract.profiles | Where-Object id -CEQ $Report.profileId)
    if ($profiles.Count -ne 1) { throw 'Unknown profile' }
    $profile = $profiles[0]
    Assert-ProbeFields $Report.host $Contract.requiredHostFields 'host'
    $version = $null
    if (-not [version]::TryParse([string]$Report.host.psVersion,[ref]$version)) { throw 'Invalid PowerShell version' }
    if (($version.Major.ToString()+'.'+$version.Minor.ToString()) -cne $profile.versionPrefix -or $Report.host.psEdition -cne $profile.edition -or $Report.host.os -cne $profile.os) { throw 'Host/profile mismatch' }
    if ($Report.host.moduleAutoLoading -cne 'None' -or $Report.host.scope -cne 'LOCAL_DISCOVERY_ONLY') { throw 'Unsafe discovery scope' }
    foreach ($field in @('osVersion','architecture')) {
        if ([string]::IsNullOrWhiteSpace([string]$Report.host.$field)) { throw "Missing host metadata: $field" }
    }
    $expected = @{}
    foreach ($row in $Matrix.matrix | Where-Object platform -CEQ $Report.profileId) { $expected.Add($row.key,$row) }
    if ($expected.Count -eq 0 -or @($Report.records).Count -ne $expected.Count) { throw 'Evidence coverage mismatch' }
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($record in $Report.records) {
        Assert-ProbeFields $record $Contract.requiredRecordFields 'record'
        if (-not $seen.Add([string]$record.key) -or -not $expected.ContainsKey($record.key) -or $record.effectiveName -cne $expected[$record.key].effectiveName) { throw 'Evidence key mismatch' }
        if ($record.discovery -cnotin $Contract.discoveryStatuses -or $record.execution -cne 'NOT_TESTED') { throw 'Invalid evidence state' }
        if ([string]::IsNullOrWhiteSpace([string]$record.reason) -or $null -eq $record.matches) { throw 'Missing discovery detail' }
        $count = @($record.matches).Count
        if ($record.discovery -in @('FOUND_LOADED','FOUND_AVAILABLE_METADATA') -and $count -ne 1) { throw 'Found state requires one match' }
        if ($record.discovery -eq 'AMBIGUOUS' -and $count -lt 2) { throw 'Ambiguous state requires multiple matches' }
        if ($record.discovery -in @('NOT_FOUND_IN_SCOPE','SKIPPED','ERROR') -and $count -ne 0) { throw 'Non-found state cannot contain matches' }
        foreach ($match in $record.matches) {
            Assert-ProbeFields $match $Contract.requiredMatchFields 'match'
            if ($match.commandType -cnotin $Contract.commandTypes -or $match.source -cnotin $Contract.evidenceSources -or $match.source -ceq 'NONE' -or $match.moduleLoaded -isnot [bool] -or [string]::IsNullOrWhiteSpace([string]$match.name)) { throw 'Invalid match metadata' }
            if ($match.source -ceq 'MODULE_EXPORT_METADATA' -and ([string]::IsNullOrWhiteSpace([string]$match.moduleName) -or [string]::IsNullOrWhiteSpace([string]$match.moduleVersion))) { throw 'Module metadata incomplete' }
            if ($record.discovery -ceq 'FOUND_AVAILABLE_METADATA' -and ($match.source -cne 'MODULE_EXPORT_METADATA' -or $match.moduleLoaded)) { throw 'Invalid available-module evidence' }
            if ($record.discovery -ceq 'FOUND_LOADED' -and $match.source -cnotin @('SESSION_COMMAND_TABLE','APPLICATION_PATH')) { throw 'Invalid session evidence' }
        }
    }
    return $true
}
Export-ModuleMember -Function Assert-ProbeEvidence
