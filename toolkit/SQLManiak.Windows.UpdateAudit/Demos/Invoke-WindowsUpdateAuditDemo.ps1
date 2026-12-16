#Requires -Version 7.4
[CmdletBinding(SupportsShouldProcess,ConfirmImpact='Low')]
param([Parameter(Mandatory)][string]$OutputDirectory)

$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
if (-not [IO.Path]::IsPathFullyQualified($OutputDirectory) -or $OutputDirectory.StartsWith('\\') -or
    $OutputDirectory.StartsWith('//') -or -not [IO.Directory]::Exists($OutputDirectory)) { throw 'Specify an existing approved local output directory.' }
if ($IsWindows -and $OutputDirectory.Substring(2).Contains(':')) { throw 'Alternate streams are not supported.' }
$directory=[IO.Path]::GetFullPath($OutputDirectory)
$root=Split-Path $PSScriptRoot -Parent
Import-Module (Join-Path $root 'SQLManiak.Windows.UpdateAudit.psd1') -Force
$baseline=Import-SqlManiakWindowsUpdateBaseline -Path (Join-Path $PSScriptRoot 'Fixtures/training-baseline.json')
$asOf=[datetimeoffset]'2026-02-03T12:00:00Z'

function New-DemoSource {
    param([string]$Name,[string]$Status,[AllowEmptyCollection()][object[]]$Records=@())
    [pscustomobject]@{
        Source=$Name;Status=$Status;Reason=$(if ($Status -eq 'Partial') {'SyntheticLimitedSystemState'} else {''});Records=@($Records)
        RecordCount=$(if ($Status -in 'Observed','Partial') {$Records.Count} else {$null})
        TotalAvailable=$null
    }
}
function New-DemoNode {
    param([string]$Request,[string]$Name,[int]$Ubr,[string]$Kb,[string]$Time,[bool]$Pending)
    $signal=if ($Pending) {'SignalObserved'} else {'NoSelectedSignalObserved'}
    $cbs=if ($Pending) {'Observed'} else {'NotObserved'}
    [pscustomobject]@{
        SchemaVersion=1;RequestedComputerName=$Request;ComputerName=$Name;StartedUtc=$Time;CompletedUtc=$Time;ComplianceStatus='NotAssessed'
        Sources=@(
            New-DemoSource -Name OperatingSystem -Status Observed -Records @([pscustomobject]@{ComputerName=$Name;BuildNumber='20348';Caption='Synthetic Windows'})
            New-DemoSource -Name QFE -Status Observed -Records @([pscustomobject]@{Id=$Kb;State='ReportedByQFE';Description='Synthetic example only'})
            New-DemoSource -Name DISM -Status Observed -Records @([pscustomobject]@{Id='Package_for_SYNTHETIC';State='Installed'})
            New-DemoSource -Name WUAHistory -Status NotRequested
            New-DemoSource -Name SystemState -Status Partial -Records @([pscustomobject]@{
                ObservedUtc=$Time;BuildNumber='20348';RegistryBuildNumber='20348';UBR=$Ubr;FullBuild="20348.$Ubr";BuildStatus='Observed';BootStatus='Unknown';LastBootUtc=$null;UptimeSeconds=$null
                RebootAssessment=$signal;CBSRebootPending=$cbs;WindowsUpdateRebootRequired='NotObserved'
                PendingFileRenameOperations='NotObserved';PendingFileRenameOperations2='NotObserved';WuaRebootRequired='NotObserved'
            })
        )
    }
}
$before=@(
    New-DemoNode -Request 'node-a.example.test' -Name 'NODE-A' -Ubr 199 -Kb KB9999901 -Time '2026-02-03T09:00:00Z' -Pending $false
    New-DemoNode -Request 'NODE-B' -Name 'NODE-B' -Ubr 199 -Kb KB9999901 -Time '2026-02-03T09:01:00Z' -Pending $true
)
$after=@(
    New-DemoNode -Request 'node-a.example.test' -Name 'NODE-A' -Ubr 200 -Kb KB9999902 -Time '2026-02-03T10:00:00Z' -Pending $false
    New-DemoNode -Request 'NODE-B' -Name 'NODE-B' -Ubr 199 -Kb KB9999901 -Time '2026-02-03T10:01:00Z' -Pending $true
)
$group=[pscustomobject]@{ClusterName='SYNTHETIC-FCI';Nodes=$baseline.Targets}
$beforePath=Join-Path $directory 'training-before.json'
$afterPath=Join-Path $directory 'training-after.json'
$htmlPath=Join-Path $directory 'training-audit.html'
foreach ($path in @($beforePath,$afterPath,$htmlPath)) {
    if (Test-Path -LiteralPath $path) {throw 'Training artifact already exists; choose an empty output directory.'}
}
if ($PSCmdlet.ShouldProcess($directory,'Create three synthetic training artifacts')) {
    Export-SqlManiakWindowsUpdateSnapshot -Inventory $before -Path $beforePath | Out-Null
    Export-SqlManiakWindowsUpdateSnapshot -Inventory $after -Path $afterPath | Out-Null
    $left=Import-SqlManiakWindowsUpdateSnapshot -Path $beforePath
    $right=Import-SqlManiakWindowsUpdateSnapshot -Path $afterPath
    $delta=@(Compare-SqlManiakWindowsUpdateSnapshot -Before $left -After $right)
    $assessment=@(Test-SqlManiakWindowsUpdateCompliance -Inventory $right.Inventory -Baseline $baseline -AsOfUtc $asOf)
    $pairs=@(Compare-SqlManiakWindowsUpdateFciNode -Inventory $right.Inventory -Group $group -AsOfUtc $asOf)
    Export-SqlManiakWindowsUpdateHtmlReport -Inventory $right.Inventory -Baseline $baseline -FciGroup @($group) -SnapshotDelta $delta -AsOfUtc $asOf -Path $htmlPath | Out-Null
    [pscustomobject]@{Synthetic=$true;EvaluatedUtc=$asOf.ToString('o');BeforePath=$beforePath;AfterPath=$afterPath;HtmlPath=$htmlPath;Compliance=$assessment;Pairs=$pairs;Delta=$delta}
}
