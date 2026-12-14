#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][switch]$ExecuteLocal,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$true
if (-not $ExecuteLocal -or -not $IsWindows -or -not [Environment]::Is64BitProcess) { throw 'Run on a trusted 64-bit Windows lab with explicit ExecuteLocal' }
$root=Split-Path -Parent $PSScriptRoot
$imageRef='mcr.microsoft.com/dotnet/sdk@sha256:aff8e56307cc2389d1b07d60a2d9512402361d445be6e24630e1edf89ae50bcd'
$docker=[string](Get-Command -Name docker.exe -CommandType Application | Select-Object -First 1).Source
if ((& $docker info --format '{{.OSType}}') -cne 'linux') { throw 'Docker must use Linux containers' }
$image=@((& $docker image inspect $imageRef | ConvertFrom-Json))
if ($image.Count -ne 1 -or $image[0].Os -cne 'linux' -or $image[0].Architecture -cne 'amd64' -or $imageRef -cnotin $image[0].RepoDigests) { throw 'Linux image identity mismatch' }
if (-not $OutputRoot) { $OutputRoot=Join-Path $root 'artifacts/phase-01c4e/PS76_LINUX' }
$out=Join-Path ($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputRoot)) ([guid]::NewGuid().ToString())
$null=New-Item -ItemType Directory -Path $out
$mounts=@(
    '--mount',"type=bind,source=$PSScriptRoot,target=/lab/scripts,readonly"
    '--mount',"type=bind,source=$(Join-Path $root 'docs/compatibility'),target=/lab/docs/compatibility,readonly"
    '--mount',"type=bind,source=$(Join-Path $root 'demos/Runtime'),target=/lab/demos/Runtime,readonly"
    '--mount',"type=bind,source=$out,target=/output"
)
$id=$null
try {
    $id=& $docker create --pull never --platform linux/amd64 --network none --read-only --cap-drop ALL --security-opt no-new-privileges --user '1000:1000' --tmpfs '/tmp:rw,nosuid,nodev,mode=1777' --env HOME=/tmp --env POWERSHELL_TELEMETRY_OPTOUT=1 --workdir /tmp @mounts --entrypoint pwsh $imageRef -NoLogo -NoProfile -NonInteractive -File /lab/scripts/Invoke-TrainingRuntime.ps1 -ExecuteLocal -Profile PS76_LINUX -OutputRoot /output
    if ($id -cnotmatch '^[0-9a-f]{64}$') { throw 'Invalid container ID' }
    $details=@((& $docker inspect $id | ConvertFrom-Json))[0]
    if ($details.Image -cne $image[0].Id -or $details.HostConfig.NetworkMode -cne 'none' -or -not $details.HostConfig.ReadonlyRootfs) { throw 'Container isolation mismatch' }
    & $docker start -a $id
    if ([string](& $docker inspect --format '{{.State.ExitCode}}' $id) -cne '0') { throw 'Linux training container failed' }
    $dirs=@(Get-ChildItem -LiteralPath $out -Directory)
    if ($dirs.Count -ne 1) { throw 'Unexpected Linux output count' }
    $report=Get-Content -LiteralPath (Join-Path $dirs[0].FullName 'training-results.json') -Raw | ConvertFrom-Json
    if ($report.profileId -cne 'PS76_LINUX' -or @($report.records | Where-Object status -CEQ 'PASS').Count -ne 18) { throw 'Linux local coverage mismatch' }
    [ordered]@{imageReference=$imageRef;imageId=$image[0].Id;containerId=$id;network='none';readOnlyRoot=$true;readOnlyInput=$true;platform='linux/amd64'} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $dirs[0].FullName 'container-summary.json') -Encoding utf8
    Write-Host "Linux package: $($dirs[0].FullName)"
} finally { if ($id -match '^[0-9a-f]{64}$') { & $docker rm -f $id | Out-Null } }
