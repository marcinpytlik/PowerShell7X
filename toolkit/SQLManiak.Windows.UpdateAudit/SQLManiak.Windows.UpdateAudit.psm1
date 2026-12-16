Set-StrictMode -Version Latest

$script:UpdateAuditWorkerRoot = Join-Path $PSScriptRoot 'Private'
. (Join-Path $script:UpdateAuditWorkerRoot 'InventoryCore.ps1')
. (Join-Path $script:UpdateAuditWorkerRoot 'SystemState.ps1')
. (Join-Path $script:UpdateAuditWorkerRoot 'RemoteCollection.ps1')
. (Join-Path $script:UpdateAuditWorkerRoot 'BatchCollection.ps1')
. (Join-Path $script:UpdateAuditWorkerRoot 'Snapshot.ps1')
. (Join-Path $script:UpdateAuditWorkerRoot 'Compliance.ps1')
. (Join-Path $script:UpdateAuditWorkerRoot 'FciComparison.ps1')
. (Join-Path $script:UpdateAuditWorkerRoot 'HtmlReport.ps1')

function Get-SqlManiakWindowsUpdateInventory {
    <#
    .SYNOPSIS
    Collects read-only Windows update evidence with explicit target scope.
    .DESCRIPTION
    Local: OS and QFE, optional DISM, WUA history and local system state. Remote CIM: OS/QFE via caller-owned CimSession. Remote PowerShell: full optional local source collection on target via caller-owned PSSession. Sequential; no session creation, scanning or update actions.
    #>
    [CmdletBinding(DefaultParameterSetName='Local')]
    param(
        [Parameter(Mandatory, ParameterSetName='Local')][switch] $Local,
        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName='Remote')]
        [ValidateNotNullOrEmpty()][Microsoft.Management.Infrastructure.CimSession[]] $CimSession,
        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName='RemotePowerShell')]
        [ValidateNotNullOrEmpty()][System.Management.Automation.Runspaces.PSSession[]] $PSSession,
        [Parameter(ParameterSetName='Local')][Parameter(ParameterSetName='RemotePowerShell')][switch] $IncludePackages,
        [Parameter(ParameterSetName='Local')][Parameter(ParameterSetName='RemotePowerShell')][switch] $IncludeHistory,
        [Parameter(ParameterSetName='Local')][Parameter(ParameterSetName='RemotePowerShell')][switch] $IncludeSystemState,
        [Parameter(ParameterSetName='Local')][Parameter(ParameterSetName='RemotePowerShell')][ValidateRange(1,10000)][int] $HistoryLimit = 200,
        [ValidateRange(1,300)][int] $OperationTimeoutSec = 30
    )
    process {
        if ($PSCmdlet.ParameterSetName -eq 'Local' -and -not $Local) { throw 'Specify -Local explicitly.' }
        if (-not $IsWindows) { throw 'Live inventory requires PowerShell 7.x on Windows.' }
        if ($PSCmdlet.ParameterSetName -eq 'RemotePowerShell') {
            foreach ($session in $PSSession) {
                Invoke-UpdateAuditRemoteSession -Session $session -IncludePackages ([bool]$IncludePackages) `
                    -IncludeHistory ([bool]$IncludeHistory) -IncludeSystemState ([bool]$IncludeSystemState) `
                    -HistoryLimit $HistoryLimit -OperationTimeoutSec $OperationTimeoutSec
            }
        } else {
            $targets = @($null)
            if ($PSCmdlet.ParameterSetName -eq 'Remote') { $targets = @($CimSession) }
            foreach ($target in $targets) {
                Get-UpdateAuditTargetInventory -TargetCimSession $target -IncludePackages ([bool]$IncludePackages) `
                    -IncludeHistory ([bool]$IncludeHistory) -IncludeSystemState ([bool]$IncludeSystemState) `
                    -HistoryLimit $HistoryLimit -OperationTimeoutSec $OperationTimeoutSec
            }
        }
    }
}

function Protect-UpdateAuditCsvValue {
    param([object] $Value)
    if ($Value -is [string] -and $Value -match '^[\s\u0000-\u001f]*[=+\-@]') { return "'$Value" }
    if ($Value -is [string] -and $Value -match '^[\t\r\n]') { return "'$Value" }
    return $Value
}

function Export-SqlManiakWindowsUpdateReport {
    <#
    .SYNOPSIS
    Exports supplied snapshots; no network calls, no overwrite.
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='Low')]
    param(
        [Parameter(Mandatory,ValueFromPipeline)][psobject[]] $Inventory,
        [Parameter(Mandatory)][ValidateSet('JSON','CSV')][string] $Format,
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string] $Path
    )
    begin { $snapshots = [System.Collections.Generic.List[object]]::new() }
    process {
        foreach ($snapshot in $Inventory) {
            if ($snapshot.SchemaVersion -ne 1 -or $null -eq $snapshot.Sources) { throw 'Expected schema version 1 snapshot.' }
            $snapshots.Add($snapshot)
        }
    }
    end {
        if (-not [IO.Path]::IsPathFullyQualified($Path) -or $Path.StartsWith('\\') -or
            [IO.Path]::GetExtension($Path) -ine ".$($Format.ToLowerInvariant())") { throw 'Specify an absolute local path with the matching extension.' }
        if ($IsWindows -and $Path.Substring(2).Contains(':')) { throw 'Alternate data streams are not supported.' }
        $fullPath = [IO.Path]::GetFullPath($Path)
        $parent = [IO.Path]::GetDirectoryName($fullPath)
        if (-not [IO.Directory]::Exists($parent)) { throw 'Destination directory must already exist.' }
        if ([IO.File]::Exists($fullPath)) { throw 'Destination already exists.' }
        if ($Format -eq 'JSON') {
            $content = ConvertTo-Json -InputObject @($snapshots.ToArray()) -Depth 15
        } else {
            $flat = @(foreach ($snapshot in $snapshots) {
                foreach ($source in $snapshot.Sources) {
                    $rows = @($null) + @($source.Records)
                    foreach ($record in $rows) {
                        $row = [ordered]@{
                            ComputerName = $snapshot.ComputerName; CompletedUtc = $snapshot.CompletedUtc
                            RequestedComputerName = Get-UpdateAuditProperty $snapshot 'RequestedComputerName'
                            CollectionTransport = Get-UpdateAuditProperty $snapshot 'CollectionTransport'
                            CollectionStatus = Get-UpdateAuditProperty $snapshot 'CollectionStatus'; CollectionReason = Get-UpdateAuditProperty $snapshot 'CollectionReason'
                            TargetPowerShellVersion = Get-UpdateAuditProperty $snapshot 'TargetPowerShellVersion'; TargetPSEdition = Get-UpdateAuditProperty $snapshot 'TargetPSEdition'
                            CollectorStartedUtc = Get-UpdateAuditProperty $snapshot 'CollectorStartedUtc'; CollectorCompletedUtc = Get-UpdateAuditProperty $snapshot 'CollectorCompletedUtc'
                            BatchId = Get-UpdateAuditProperty $snapshot 'BatchId'; BatchOrdinal = Get-UpdateAuditProperty $snapshot 'BatchOrdinal'
                            CollectionDurationMilliseconds = Get-UpdateAuditProperty $snapshot 'CollectionDurationMilliseconds'; TargetTimeoutSec = Get-UpdateAuditProperty $snapshot 'TargetTimeoutSec'
                            ConnectionStartedUtc = Get-UpdateAuditProperty $snapshot 'ConnectionStartedUtc'; ConnectionCompletedUtc = Get-UpdateAuditProperty $snapshot 'ConnectionCompletedUtc'
                            CancellationStatus = Get-UpdateAuditProperty $snapshot 'CancellationStatus'; JobCleanupStatus = Get-UpdateAuditProperty $snapshot 'JobCleanupStatus' 
                            Source = $source.Source; Status = $source.Status; Reason = $source.Reason
                            RecordCount = $source.RecordCount; TotalAvailable = $source.TotalAvailable
                            RowType = $(if ($null -eq $record) { 'SourceSummary' } else { 'Record' })
                            Id = Get-UpdateAuditProperty $record 'Id'; Description = Get-UpdateAuditProperty $record 'Description'
                            State = Get-UpdateAuditProperty $record 'State'; KB = (@(Get-UpdateAuditProperty $record 'KB') -join ';')
                            DateRaw = Get-UpdateAuditProperty $record 'DateRaw'; DateIso = Get-UpdateAuditProperty $record 'DateIso'
                            DateStatus = Get-UpdateAuditProperty $record 'DateStatus'; Operation = Get-UpdateAuditProperty $record 'Operation'
                            ResultCode = Get-UpdateAuditProperty $record 'ResultCode'; HResult = Get-UpdateAuditProperty $record 'HResult'
                            Revision = Get-UpdateAuditProperty $record 'Revision'; OSVersion = Get-UpdateAuditProperty $record 'Version'
                            OSCaption = Get-UpdateAuditProperty $record 'Caption'; OSBuild = Get-UpdateAuditProperty $record 'BuildNumber'
                            OSArchitecture = Get-UpdateAuditProperty $record 'Architecture'; ObservedComputerName = Get-UpdateAuditProperty $record 'ComputerName'
                            StateObservedUtc = Get-UpdateAuditProperty $record 'ObservedUtc'
                            RegistryBuildNumber = Get-UpdateAuditProperty $record 'RegistryBuildNumber'; UBR = Get-UpdateAuditProperty $record 'UBR'
                            FullBuild = Get-UpdateAuditProperty $record 'FullBuild'; BuildStatus = Get-UpdateAuditProperty $record 'BuildStatus'
                            LastBootUtc = Get-UpdateAuditProperty $record 'LastBootUtc'; UptimeSeconds = Get-UpdateAuditProperty $record 'UptimeSeconds'
                            BootStatus = Get-UpdateAuditProperty $record 'BootStatus'; RebootAssessment = Get-UpdateAuditProperty $record 'RebootAssessment'
                            CBSRebootPending = Get-UpdateAuditProperty $record 'CBSRebootPending'
                            WindowsUpdateRebootRequired = Get-UpdateAuditProperty $record 'WindowsUpdateRebootRequired'
                            PendingFileRenameOperations = Get-UpdateAuditProperty $record 'PendingFileRenameOperations'
                            PendingFileRenameOperations2 = Get-UpdateAuditProperty $record 'PendingFileRenameOperations2'
                            WuaRebootRequired = Get-UpdateAuditProperty $record 'WuaRebootRequired'
                        }
                        foreach ($key in @($row.Keys)) { $row[$key] = Protect-UpdateAuditCsvValue $row[$key] }
                        [pscustomobject] $row
                    }
                }
            })
            $content = ($flat | ConvertTo-Csv -NoTypeInformation) -join [Environment]::NewLine
        }
        if ($PSCmdlet.ShouldProcess($fullPath, "Create $Format update audit report")) {
            $bytes = [Text.UTF8Encoding]::new($false).GetBytes($content + [Environment]::NewLine)
            $stream = [IO.File]::Open($fullPath, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
            try { $stream.Write($bytes, 0, $bytes.Length) } finally { $stream.Dispose() }
            Get-Item -LiteralPath $fullPath
        }
    }
}

Export-ModuleMember -Function Get-SqlManiakWindowsUpdateInventory,Export-SqlManiakWindowsUpdateReport,Get-SqlManiakWindowsUpdateBatch,Export-SqlManiakWindowsUpdateSnapshot,Import-SqlManiakWindowsUpdateSnapshot,Compare-SqlManiakWindowsUpdateSnapshot,Import-SqlManiakWindowsUpdateBaseline,Test-SqlManiakWindowsUpdateCompliance,Compare-SqlManiakWindowsUpdateFciNode,Export-SqlManiakWindowsUpdateHtmlReport
