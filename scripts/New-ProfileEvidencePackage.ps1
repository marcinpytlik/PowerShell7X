#Requires -Version 7.6
[CmdletBinding()]
param([Parameter(Mandatory)][ValidateSet('WINPS51','PS76_WINDOWS','PS76_LINUX')][string]$ProfileId,[string]$MatrixPath,[string]$OutputRoot,[string]$ImageReference)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$true
if (-not $IsWindows -or -not [Environment]::Is64BitProcess) { throw 'Run in 64-bit PowerShell 7.6 on Windows' }
$root=Split-Path -Parent $PSScriptRoot
if ($PSVersionTable.PSVersion.Major -ne 7 -or $PSVersionTable.PSVersion.Minor -ne 6) { throw 'Orchestrator must be PowerShell 7.6' }
$phase=switch ($ProfileId) {'WINPS51' {'01C.3e'} 'PS76_WINDOWS' {'01C.3f'} 'PS76_LINUX' {'01C.3g'}}
$containerData=$null
if ($ProfileId -eq 'PS76_LINUX') {
    if ($ImageReference -cnotmatch '^mcr\.microsoft\.com/(?:powershell|dotnet/sdk)@sha256:[0-9a-f]{64}
if (-not $MatrixPath) { $MatrixPath=Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
if (-not $OutputRoot) { $OutputRoot=Join-Path $root ('artifacts/phase-'+$phase.ToLowerInvariant().Replace('.','')+'/'+$ProfileId) }
$MatrixPath=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($MatrixPath)
$OutputRoot=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputRoot)
$commit=git -C $root rev-parse HEAD
if (@(git -C $root status --porcelain --untracked-files=all).Count -ne 0) { throw 'Repository must be clean' }
Import-Module (Join-Path $PSScriptRoot 'Private/ProbeEvidence.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/CommandResolution.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/EvidencePackage.psm1') -Force
$hash=(Get-FileHash -LiteralPath $MatrixPath).Hash
$dir=Join-Path $OutputRoot ([guid]::NewGuid().ToString())
$null=New-Item -ItemType Directory -Path $dir
try {
    Copy-Item -LiteralPath $MatrixPath -Destination (Join-Path $dir 'matrix.json')
    Copy-Item -LiteralPath (Join-Path $root 'docs/compatibility/probe-evidence-schema.json') -Destination (Join-Path $dir 'contract.json')
    if ($ProfileId -eq 'PS76_LINUX') { $out=Join-Path $dir 'container-output'; $null=New-Item -ItemType Directory -Path $out }
    foreach ($name in @('evidence.json','repeat-evidence.json')) {
        if ($ProfileId -eq 'PS76_LINUX') {
            $mounts=@(
                '--mount',"type=bind,source=$PSScriptRoot,target=/probe/scripts,readonly"
                '--mount',"type=bind,source=$(Join-Path $root 'docs/compatibility'),target=/probe/docs/compatibility,readonly"
                '--mount',"type=bind,source=$(Join-Path $root 'docs/audit'),target=/probe/docs/audit,readonly"
                '--mount',"type=bind,source=$(Join-Path $dir 'matrix.json'),target=/input/matrix.json,readonly"
                '--mount',"type=bind,source=$out,target=/output"
            )
            $id=$null
            try {
                $id=(& $docker create --pull never --platform linux/amd64 --network none --read-only --cap-drop ALL --security-opt no-new-privileges --user '1000:1000' --tmpfs '/tmp:rw,nosuid,nodev,mode=1777' --env HOME=/tmp --env POWERSHELL_TELEMETRY_OPTOUT=1 --workdir /tmp @mounts --entrypoint pwsh $ImageReference -NoLogo -NoProfile -NonInteractive -File /probe/scripts/Invoke-CompatibilityProbe.ps1 -MatrixPath /input/matrix.json -OutputPath "/output/$name" -IncludeModuleMetadata -IncludeResolution)
                if ($id -notmatch '^[0-9a-f]{64}
    }
    if ($ProfileId -eq 'PS76_LINUX') {
        foreach ($name in @('evidence.json','repeat-evidence.json')) { Move-Item -LiteralPath (Join-Path $out $name) -Destination (Join-Path $dir $name) }
        if (@(Get-ChildItem -LiteralPath $out -Force).Count -ne 0) { throw 'Unexpected container output' }
        Remove-Item -LiteralPath $out
    }
    $matrix=Read-EvidenceJson (Join-Path $dir 'matrix.json')
    $contract=Read-EvidenceJson (Join-Path $dir 'contract.json')
    $first=Read-EvidenceJson (Join-Path $dir 'evidence.json')
    $second=Read-EvidenceJson (Join-Path $dir 'repeat-evidence.json')
    $null=Assert-ProfileReport $first $matrix $hash $contract $ProfileId
    $null=Assert-ProfileReport $second $matrix $hash $contract $ProfileId
    Write-EvidenceJson (Join-Path $dir 'host-summary.json') $first.host
    $first.records | Select-Object key,effectiveName,discovery,execution | Export-Csv -LiteralPath (Join-Path $dir 'discovery-summary.csv') -NoTypeInformation -Encoding utf8
    $first.moduleInventory | Select-Object name,version,loaded,exportMetadataStatus,@{n='exportCount';e={$_.exports.Count}} | Export-Csv -LiteralPath (Join-Path $dir 'module-summary.csv') -NoTypeInformation -Encoding utf8
    $first.resolution | Select-Object key,originalName,collision,aliasComparison,precedence,execution | Export-Csv -LiteralPath (Join-Path $dir 'resolution-summary.csv') -NoTypeInformation -Encoding utf8
    $index=@{}; foreach ($row in $first.records) { $index.Add($row.key,$row.discovery) }
    $changes=@($second.records | Where-Object { $_.discovery -cne $index[$_.key] }).Count
    $index=@{}; foreach ($row in $first.resolution) { $index.Add($row.key,($row.collision+'|'+$row.alias.state+'|'+$row.aliasComparison)) }
    $resolutionChanges=@($second.resolution | Where-Object { ($_.collision+'|'+$_.alias.state+'|'+$_.aliasComparison) -cne $index[$_.key] }).Count
    if ($changes -ne 0 -or $resolutionChanges -ne 0) { throw "Repeat drift: discovery=$changes resolution=$resolutionChanges" }
    if ((Get-FileHash -LiteralPath $MatrixPath).Hash -cne $hash -or (git -C $root rev-parse HEAD) -cne $commit -or @(git -C $root status --porcelain --untracked-files=all).Count -ne 0) { throw 'Input or collector changed during collection' }
    Write-EvidenceJson (Join-Path $dir 'validation.json') ([ordered]@{status='PASS';discoveryChanges=$changes;resolutionChanges=$resolutionChanges;records=$first.records.Count;execution='NOT_TESTED'})
    if ($ProfileId -eq 'PS76_LINUX') { Write-EvidenceJson (Join-Path $dir 'container-summary.json') $containerData }
    $entries=@(Get-ChildItem -LiteralPath $dir -File | Sort-Object Name | ForEach-Object { [ordered]@{name=$_.Name;bytes=$_.Length;sha256=(Get-FileHash -LiteralPath $_.FullName).Hash} })
    Write-EvidenceJson (Join-Path $dir 'evidence-manifest.json') ([ordered]@{schemaVersion=1;profileId=$ProfileId;collectorCommit=$commit;upstreamCommit=$first.upstreamCommit;matrixSha256=$hash;runId=$first.runId;repeatRunId=$second.runId;files=$entries})
    $null=Assert-ProfilePackage $dir $ProfileId
    Write-Host "PHASE $phase COLLECTION PASS - $ProfileId, 188 records, repeat stable, $($entries.Count) hashed files; execution NOT_TESTED."
    Write-Host "Package: $dir"
} catch {
    Write-Warning "Collection failed; incomplete package retained for diagnosis: $dir"
    throw
}
) { throw 'Specify a locally available Microsoft PowerShell image by immutable digest' }
    $docker=(Get-Command docker -CommandType Application -ErrorAction Stop).Source
    if ((& $docker info --format '{{.OSType}}') -cne 'linux') { throw 'Docker must use Linux containers' }
    $image=@((& $docker image inspect $ImageReference | ConvertFrom-Json))
    if ($image.Count -ne 1 -or $image[0].Os -cne 'linux' -or $image[0].Architecture -cne 'amd64' -or $ImageReference -cnotin $image[0].RepoDigests) { throw 'Linux amd64 image identity mismatch' }
    $containerData=[ordered]@{imageReference=$ImageReference;imageId=$image[0].Id;platform='linux/amd64';network='none';readOnlyInput=$true;readOnlyRoot=$true;freshContainers=2;containerIds=@()}
} else {
    if ($ImageReference) { throw 'ImageReference is only for PS76_LINUX' }
    $exe=if ($ProfileId -eq 'WINPS51') { Join-Path $env:SystemRoot 'System32/WindowsPowerShell/v1.0/powershell.exe' } else { Join-Path $PSHOME 'pwsh.exe' }
    if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Profile executable not found' }
}
if (-not $MatrixPath) { $MatrixPath=Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
if (-not $OutputRoot) { $OutputRoot=Join-Path $root ('artifacts/phase-'+$phase.ToLowerInvariant().Replace('.','')+'/'+$ProfileId) }
$MatrixPath=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($MatrixPath)
$OutputRoot=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputRoot)
$commit=git -C $root rev-parse HEAD
if (@(git -C $root status --porcelain --untracked-files=all).Count -ne 0) { throw 'Repository must be clean' }
Import-Module (Join-Path $PSScriptRoot 'Private/ProbeEvidence.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/CommandResolution.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/EvidencePackage.psm1') -Force
$hash=(Get-FileHash -LiteralPath $MatrixPath).Hash
$dir=Join-Path $OutputRoot ([guid]::NewGuid().ToString())
$null=New-Item -ItemType Directory -Path $dir
try {
    Copy-Item -LiteralPath $MatrixPath -Destination (Join-Path $dir 'matrix.json')
    Copy-Item -LiteralPath (Join-Path $root 'docs/compatibility/probe-evidence-schema.json') -Destination (Join-Path $dir 'contract.json')
    foreach ($name in @('evidence.json','repeat-evidence.json')) {
        & $exe -NoProfile -NonInteractive -File (Join-Path $PSScriptRoot 'Invoke-CompatibilityProbe.ps1') -MatrixPath (Join-Path $dir 'matrix.json') -OutputPath (Join-Path $dir $name) -IncludeModuleMetadata -IncludeResolution
    }
    $matrix=Read-EvidenceJson (Join-Path $dir 'matrix.json')
    $contract=Read-EvidenceJson (Join-Path $dir 'contract.json')
    $first=Read-EvidenceJson (Join-Path $dir 'evidence.json')
    $second=Read-EvidenceJson (Join-Path $dir 'repeat-evidence.json')
    $null=Assert-ProfileReport $first $matrix $hash $contract $ProfileId
    $null=Assert-ProfileReport $second $matrix $hash $contract $ProfileId
    Write-EvidenceJson (Join-Path $dir 'host-summary.json') $first.host
    $first.records | Select-Object key,effectiveName,discovery,execution | Export-Csv -LiteralPath (Join-Path $dir 'discovery-summary.csv') -NoTypeInformation -Encoding utf8
    $first.moduleInventory | Select-Object name,version,loaded,exportMetadataStatus,@{n='exportCount';e={$_.exports.Count}} | Export-Csv -LiteralPath (Join-Path $dir 'module-summary.csv') -NoTypeInformation -Encoding utf8
    $first.resolution | Select-Object key,originalName,collision,aliasComparison,precedence,execution | Export-Csv -LiteralPath (Join-Path $dir 'resolution-summary.csv') -NoTypeInformation -Encoding utf8
    $index=@{}; foreach ($row in $first.records) { $index.Add($row.key,$row.discovery) }
    $changes=@($second.records | Where-Object { $_.discovery -cne $index[$_.key] }).Count
    $index=@{}; foreach ($row in $first.resolution) { $index.Add($row.key,($row.collision+'|'+$row.alias.state+'|'+$row.aliasComparison)) }
    $resolutionChanges=@($second.resolution | Where-Object { ($_.collision+'|'+$_.alias.state+'|'+$_.aliasComparison) -cne $index[$_.key] }).Count
    if ($changes -ne 0 -or $resolutionChanges -ne 0) { throw "Repeat drift: discovery=$changes resolution=$resolutionChanges" }
    if ((Get-FileHash -LiteralPath $MatrixPath).Hash -cne $hash -or (git -C $root rev-parse HEAD) -cne $commit -or @(git -C $root status --porcelain --untracked-files=all).Count -ne 0) { throw 'Input or collector changed during collection' }
    Write-EvidenceJson (Join-Path $dir 'validation.json') ([ordered]@{status='PASS';discoveryChanges=$changes;resolutionChanges=$resolutionChanges;records=$first.records.Count;execution='NOT_TESTED'})
    $entries=@(Get-ChildItem -LiteralPath $dir -File | Sort-Object Name | ForEach-Object { [ordered]@{name=$_.Name;bytes=$_.Length;sha256=(Get-FileHash -LiteralPath $_.FullName).Hash} })
    Write-EvidenceJson (Join-Path $dir 'evidence-manifest.json') ([ordered]@{schemaVersion=1;profileId=$ProfileId;collectorCommit=$commit;upstreamCommit=$first.upstreamCommit;matrixSha256=$hash;runId=$first.runId;repeatRunId=$second.runId;files=$entries})
    $null=Assert-ProfilePackage $dir $ProfileId
    Write-Host "PHASE $phase COLLECTION PASS - $ProfileId, 188 records, repeat stable, 9 hashed files; execution NOT_TESTED."
    Write-Host "Package: $dir"
} catch {
    Write-Warning "Collection failed; incomplete package retained for diagnosis: $dir"
    throw
}
) { throw 'Invalid container ID' }
                $details=@((& $docker inspect $id | ConvertFrom-Json))[0]
                if ($details.Image -cne $containerData.imageId -or $details.HostConfig.NetworkMode -cne 'none' -or -not $details.HostConfig.ReadonlyRootfs) { throw 'Container isolation mismatch' }
                $containerData.containerIds+=@($id)
                & $docker start -a $id
                $exitCode=& $docker inspect --format '{{.State.ExitCode}}' $id
                if ($exitCode -cne '0') { throw "Probe container exit: $exitCode" }
            } finally { if ($id -match '^[0-9a-f]{64}
    }
    $matrix=Read-EvidenceJson (Join-Path $dir 'matrix.json')
    $contract=Read-EvidenceJson (Join-Path $dir 'contract.json')
    $first=Read-EvidenceJson (Join-Path $dir 'evidence.json')
    $second=Read-EvidenceJson (Join-Path $dir 'repeat-evidence.json')
    $null=Assert-ProfileReport $first $matrix $hash $contract $ProfileId
    $null=Assert-ProfileReport $second $matrix $hash $contract $ProfileId
    Write-EvidenceJson (Join-Path $dir 'host-summary.json') $first.host
    $first.records | Select-Object key,effectiveName,discovery,execution | Export-Csv -LiteralPath (Join-Path $dir 'discovery-summary.csv') -NoTypeInformation -Encoding utf8
    $first.moduleInventory | Select-Object name,version,loaded,exportMetadataStatus,@{n='exportCount';e={$_.exports.Count}} | Export-Csv -LiteralPath (Join-Path $dir 'module-summary.csv') -NoTypeInformation -Encoding utf8
    $first.resolution | Select-Object key,originalName,collision,aliasComparison,precedence,execution | Export-Csv -LiteralPath (Join-Path $dir 'resolution-summary.csv') -NoTypeInformation -Encoding utf8
    $index=@{}; foreach ($row in $first.records) { $index.Add($row.key,$row.discovery) }
    $changes=@($second.records | Where-Object { $_.discovery -cne $index[$_.key] }).Count
    $index=@{}; foreach ($row in $first.resolution) { $index.Add($row.key,($row.collision+'|'+$row.alias.state+'|'+$row.aliasComparison)) }
    $resolutionChanges=@($second.resolution | Where-Object { ($_.collision+'|'+$_.alias.state+'|'+$_.aliasComparison) -cne $index[$_.key] }).Count
    if ($changes -ne 0 -or $resolutionChanges -ne 0) { throw "Repeat drift: discovery=$changes resolution=$resolutionChanges" }
    if ((Get-FileHash -LiteralPath $MatrixPath).Hash -cne $hash -or (git -C $root rev-parse HEAD) -cne $commit -or @(git -C $root status --porcelain --untracked-files=all).Count -ne 0) { throw 'Input or collector changed during collection' }
    Write-EvidenceJson (Join-Path $dir 'validation.json') ([ordered]@{status='PASS';discoveryChanges=$changes;resolutionChanges=$resolutionChanges;records=$first.records.Count;execution='NOT_TESTED'})
    $entries=@(Get-ChildItem -LiteralPath $dir -File | Sort-Object Name | ForEach-Object { [ordered]@{name=$_.Name;bytes=$_.Length;sha256=(Get-FileHash -LiteralPath $_.FullName).Hash} })
    Write-EvidenceJson (Join-Path $dir 'evidence-manifest.json') ([ordered]@{schemaVersion=1;profileId=$ProfileId;collectorCommit=$commit;upstreamCommit=$first.upstreamCommit;matrixSha256=$hash;runId=$first.runId;repeatRunId=$second.runId;files=$entries})
    $null=Assert-ProfilePackage $dir $ProfileId
    Write-Host "PHASE $phase COLLECTION PASS - $ProfileId, 188 records, repeat stable, 9 hashed files; execution NOT_TESTED."
    Write-Host "Package: $dir"
} catch {
    Write-Warning "Collection failed; incomplete package retained for diagnosis: $dir"
    throw
}
) { throw 'Specify a locally available Microsoft PowerShell image by immutable digest' }
    $docker=(Get-Command docker -CommandType Application -ErrorAction Stop).Source
    if ((& $docker info --format '{{.OSType}}') -cne 'linux') { throw 'Docker must use Linux containers' }
    $image=@((& $docker image inspect $ImageReference | ConvertFrom-Json))
    if ($image.Count -ne 1 -or $image[0].Os -cne 'linux' -or $image[0].Architecture -cne 'amd64' -or $ImageReference -cnotin $image[0].RepoDigests) { throw 'Linux amd64 image identity mismatch' }
    $containerData=[ordered]@{imageReference=$ImageReference;imageId=$image[0].Id;platform='linux/amd64';network='none';readOnlyInput=$true;readOnlyRoot=$true;freshContainers=2;containerIds=@()}
} else {
    if ($ImageReference) { throw 'ImageReference is only for PS76_LINUX' }
    $exe=if ($ProfileId -eq 'WINPS51') { Join-Path $env:SystemRoot 'System32/WindowsPowerShell/v1.0/powershell.exe' } else { Join-Path $PSHOME 'pwsh.exe' }
    if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Profile executable not found' }
}
if (-not $MatrixPath) { $MatrixPath=Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
if (-not $OutputRoot) { $OutputRoot=Join-Path $root ('artifacts/phase-'+$phase.ToLowerInvariant().Replace('.','')+'/'+$ProfileId) }
$MatrixPath=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($MatrixPath)
$OutputRoot=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputRoot)
$commit=git -C $root rev-parse HEAD
if (@(git -C $root status --porcelain --untracked-files=all).Count -ne 0) { throw 'Repository must be clean' }
Import-Module (Join-Path $PSScriptRoot 'Private/ProbeEvidence.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/CommandResolution.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/EvidencePackage.psm1') -Force
$hash=(Get-FileHash -LiteralPath $MatrixPath).Hash
$dir=Join-Path $OutputRoot ([guid]::NewGuid().ToString())
$null=New-Item -ItemType Directory -Path $dir
try {
    Copy-Item -LiteralPath $MatrixPath -Destination (Join-Path $dir 'matrix.json')
    Copy-Item -LiteralPath (Join-Path $root 'docs/compatibility/probe-evidence-schema.json') -Destination (Join-Path $dir 'contract.json')
    foreach ($name in @('evidence.json','repeat-evidence.json')) {
        & $exe -NoProfile -NonInteractive -File (Join-Path $PSScriptRoot 'Invoke-CompatibilityProbe.ps1') -MatrixPath (Join-Path $dir 'matrix.json') -OutputPath (Join-Path $dir $name) -IncludeModuleMetadata -IncludeResolution
    }
    $matrix=Read-EvidenceJson (Join-Path $dir 'matrix.json')
    $contract=Read-EvidenceJson (Join-Path $dir 'contract.json')
    $first=Read-EvidenceJson (Join-Path $dir 'evidence.json')
    $second=Read-EvidenceJson (Join-Path $dir 'repeat-evidence.json')
    $null=Assert-ProfileReport $first $matrix $hash $contract $ProfileId
    $null=Assert-ProfileReport $second $matrix $hash $contract $ProfileId
    Write-EvidenceJson (Join-Path $dir 'host-summary.json') $first.host
    $first.records | Select-Object key,effectiveName,discovery,execution | Export-Csv -LiteralPath (Join-Path $dir 'discovery-summary.csv') -NoTypeInformation -Encoding utf8
    $first.moduleInventory | Select-Object name,version,loaded,exportMetadataStatus,@{n='exportCount';e={$_.exports.Count}} | Export-Csv -LiteralPath (Join-Path $dir 'module-summary.csv') -NoTypeInformation -Encoding utf8
    $first.resolution | Select-Object key,originalName,collision,aliasComparison,precedence,execution | Export-Csv -LiteralPath (Join-Path $dir 'resolution-summary.csv') -NoTypeInformation -Encoding utf8
    $index=@{}; foreach ($row in $first.records) { $index.Add($row.key,$row.discovery) }
    $changes=@($second.records | Where-Object { $_.discovery -cne $index[$_.key] }).Count
    $index=@{}; foreach ($row in $first.resolution) { $index.Add($row.key,($row.collision+'|'+$row.alias.state+'|'+$row.aliasComparison)) }
    $resolutionChanges=@($second.resolution | Where-Object { ($_.collision+'|'+$_.alias.state+'|'+$_.aliasComparison) -cne $index[$_.key] }).Count
    if ($changes -ne 0 -or $resolutionChanges -ne 0) { throw "Repeat drift: discovery=$changes resolution=$resolutionChanges" }
    if ((Get-FileHash -LiteralPath $MatrixPath).Hash -cne $hash -or (git -C $root rev-parse HEAD) -cne $commit -or @(git -C $root status --porcelain --untracked-files=all).Count -ne 0) { throw 'Input or collector changed during collection' }
    Write-EvidenceJson (Join-Path $dir 'validation.json') ([ordered]@{status='PASS';discoveryChanges=$changes;resolutionChanges=$resolutionChanges;records=$first.records.Count;execution='NOT_TESTED'})
    $entries=@(Get-ChildItem -LiteralPath $dir -File | Sort-Object Name | ForEach-Object { [ordered]@{name=$_.Name;bytes=$_.Length;sha256=(Get-FileHash -LiteralPath $_.FullName).Hash} })
    Write-EvidenceJson (Join-Path $dir 'evidence-manifest.json') ([ordered]@{schemaVersion=1;profileId=$ProfileId;collectorCommit=$commit;upstreamCommit=$first.upstreamCommit;matrixSha256=$hash;runId=$first.runId;repeatRunId=$second.runId;files=$entries})
    $null=Assert-ProfilePackage $dir $ProfileId
    Write-Host "PHASE $phase COLLECTION PASS - $ProfileId, 188 records, repeat stable, 9 hashed files; execution NOT_TESTED."
    Write-Host "Package: $dir"
} catch {
    Write-Warning "Collection failed; incomplete package retained for diagnosis: $dir"
    throw
}
) { & $docker rm -f $id | Out-Null } }
        } else {
            & $exe -NoProfile -NonInteractive -File (Join-Path $PSScriptRoot 'Invoke-CompatibilityProbe.ps1') -MatrixPath (Join-Path $dir 'matrix.json') -OutputPath (Join-Path $dir $name) -IncludeModuleMetadata -IncludeResolution
        }
    }
    $matrix=Read-EvidenceJson (Join-Path $dir 'matrix.json')
    $contract=Read-EvidenceJson (Join-Path $dir 'contract.json')
    $first=Read-EvidenceJson (Join-Path $dir 'evidence.json')
    $second=Read-EvidenceJson (Join-Path $dir 'repeat-evidence.json')
    $null=Assert-ProfileReport $first $matrix $hash $contract $ProfileId
    $null=Assert-ProfileReport $second $matrix $hash $contract $ProfileId
    Write-EvidenceJson (Join-Path $dir 'host-summary.json') $first.host
    $first.records | Select-Object key,effectiveName,discovery,execution | Export-Csv -LiteralPath (Join-Path $dir 'discovery-summary.csv') -NoTypeInformation -Encoding utf8
    $first.moduleInventory | Select-Object name,version,loaded,exportMetadataStatus,@{n='exportCount';e={$_.exports.Count}} | Export-Csv -LiteralPath (Join-Path $dir 'module-summary.csv') -NoTypeInformation -Encoding utf8
    $first.resolution | Select-Object key,originalName,collision,aliasComparison,precedence,execution | Export-Csv -LiteralPath (Join-Path $dir 'resolution-summary.csv') -NoTypeInformation -Encoding utf8
    $index=@{}; foreach ($row in $first.records) { $index.Add($row.key,$row.discovery) }
    $changes=@($second.records | Where-Object { $_.discovery -cne $index[$_.key] }).Count
    $index=@{}; foreach ($row in $first.resolution) { $index.Add($row.key,($row.collision+'|'+$row.alias.state+'|'+$row.aliasComparison)) }
    $resolutionChanges=@($second.resolution | Where-Object { ($_.collision+'|'+$_.alias.state+'|'+$_.aliasComparison) -cne $index[$_.key] }).Count
    if ($changes -ne 0 -or $resolutionChanges -ne 0) { throw "Repeat drift: discovery=$changes resolution=$resolutionChanges" }
    if ((Get-FileHash -LiteralPath $MatrixPath).Hash -cne $hash -or (git -C $root rev-parse HEAD) -cne $commit -or @(git -C $root status --porcelain --untracked-files=all).Count -ne 0) { throw 'Input or collector changed during collection' }
    Write-EvidenceJson (Join-Path $dir 'validation.json') ([ordered]@{status='PASS';discoveryChanges=$changes;resolutionChanges=$resolutionChanges;records=$first.records.Count;execution='NOT_TESTED'})
    $entries=@(Get-ChildItem -LiteralPath $dir -File | Sort-Object Name | ForEach-Object { [ordered]@{name=$_.Name;bytes=$_.Length;sha256=(Get-FileHash -LiteralPath $_.FullName).Hash} })
    Write-EvidenceJson (Join-Path $dir 'evidence-manifest.json') ([ordered]@{schemaVersion=1;profileId=$ProfileId;collectorCommit=$commit;upstreamCommit=$first.upstreamCommit;matrixSha256=$hash;runId=$first.runId;repeatRunId=$second.runId;files=$entries})
    $null=Assert-ProfilePackage $dir $ProfileId
    Write-Host "PHASE $phase COLLECTION PASS - $ProfileId, 188 records, repeat stable, 9 hashed files; execution NOT_TESTED."
    Write-Host "Package: $dir"
} catch {
    Write-Warning "Collection failed; incomplete package retained for diagnosis: $dir"
    throw
}
) { throw 'Specify a locally available Microsoft PowerShell image by immutable digest' }
    $docker=(Get-Command docker -CommandType Application -ErrorAction Stop).Source
    if ((& $docker info --format '{{.OSType}}') -cne 'linux') { throw 'Docker must use Linux containers' }
    $image=@((& $docker image inspect $ImageReference | ConvertFrom-Json))
    if ($image.Count -ne 1 -or $image[0].Os -cne 'linux' -or $image[0].Architecture -cne 'amd64' -or $ImageReference -cnotin $image[0].RepoDigests) { throw 'Linux amd64 image identity mismatch' }
    $containerData=[ordered]@{imageReference=$ImageReference;imageId=$image[0].Id;platform='linux/amd64';network='none';readOnlyInput=$true;readOnlyRoot=$true;freshContainers=2;containerIds=@()}
} else {
    if ($ImageReference) { throw 'ImageReference is only for PS76_LINUX' }
    $exe=if ($ProfileId -eq 'WINPS51') { Join-Path $env:SystemRoot 'System32/WindowsPowerShell/v1.0/powershell.exe' } else { Join-Path $PSHOME 'pwsh.exe' }
    if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Profile executable not found' }
}
if (-not $MatrixPath) { $MatrixPath=Join-Path $root 'artifacts/phase-01c2c/compatibility-matrix.json' }
if (-not $OutputRoot) { $OutputRoot=Join-Path $root ('artifacts/phase-'+$phase.ToLowerInvariant().Replace('.','')+'/'+$ProfileId) }
$MatrixPath=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($MatrixPath)
$OutputRoot=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputRoot)
$commit=git -C $root rev-parse HEAD
if (@(git -C $root status --porcelain --untracked-files=all).Count -ne 0) { throw 'Repository must be clean' }
Import-Module (Join-Path $PSScriptRoot 'Private/ProbeEvidence.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/CommandResolution.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Private/EvidencePackage.psm1') -Force
$hash=(Get-FileHash -LiteralPath $MatrixPath).Hash
$dir=Join-Path $OutputRoot ([guid]::NewGuid().ToString())
$null=New-Item -ItemType Directory -Path $dir
try {
    Copy-Item -LiteralPath $MatrixPath -Destination (Join-Path $dir 'matrix.json')
    Copy-Item -LiteralPath (Join-Path $root 'docs/compatibility/probe-evidence-schema.json') -Destination (Join-Path $dir 'contract.json')
    foreach ($name in @('evidence.json','repeat-evidence.json')) {
        & $exe -NoProfile -NonInteractive -File (Join-Path $PSScriptRoot 'Invoke-CompatibilityProbe.ps1') -MatrixPath (Join-Path $dir 'matrix.json') -OutputPath (Join-Path $dir $name) -IncludeModuleMetadata -IncludeResolution
    }
    $matrix=Read-EvidenceJson (Join-Path $dir 'matrix.json')
    $contract=Read-EvidenceJson (Join-Path $dir 'contract.json')
    $first=Read-EvidenceJson (Join-Path $dir 'evidence.json')
    $second=Read-EvidenceJson (Join-Path $dir 'repeat-evidence.json')
    $null=Assert-ProfileReport $first $matrix $hash $contract $ProfileId
    $null=Assert-ProfileReport $second $matrix $hash $contract $ProfileId
    Write-EvidenceJson (Join-Path $dir 'host-summary.json') $first.host
    $first.records | Select-Object key,effectiveName,discovery,execution | Export-Csv -LiteralPath (Join-Path $dir 'discovery-summary.csv') -NoTypeInformation -Encoding utf8
    $first.moduleInventory | Select-Object name,version,loaded,exportMetadataStatus,@{n='exportCount';e={$_.exports.Count}} | Export-Csv -LiteralPath (Join-Path $dir 'module-summary.csv') -NoTypeInformation -Encoding utf8
    $first.resolution | Select-Object key,originalName,collision,aliasComparison,precedence,execution | Export-Csv -LiteralPath (Join-Path $dir 'resolution-summary.csv') -NoTypeInformation -Encoding utf8
    $index=@{}; foreach ($row in $first.records) { $index.Add($row.key,$row.discovery) }
    $changes=@($second.records | Where-Object { $_.discovery -cne $index[$_.key] }).Count
    $index=@{}; foreach ($row in $first.resolution) { $index.Add($row.key,($row.collision+'|'+$row.alias.state+'|'+$row.aliasComparison)) }
    $resolutionChanges=@($second.resolution | Where-Object { ($_.collision+'|'+$_.alias.state+'|'+$_.aliasComparison) -cne $index[$_.key] }).Count
    if ($changes -ne 0 -or $resolutionChanges -ne 0) { throw "Repeat drift: discovery=$changes resolution=$resolutionChanges" }
    if ((Get-FileHash -LiteralPath $MatrixPath).Hash -cne $hash -or (git -C $root rev-parse HEAD) -cne $commit -or @(git -C $root status --porcelain --untracked-files=all).Count -ne 0) { throw 'Input or collector changed during collection' }
    Write-EvidenceJson (Join-Path $dir 'validation.json') ([ordered]@{status='PASS';discoveryChanges=$changes;resolutionChanges=$resolutionChanges;records=$first.records.Count;execution='NOT_TESTED'})
    $entries=@(Get-ChildItem -LiteralPath $dir -File | Sort-Object Name | ForEach-Object { [ordered]@{name=$_.Name;bytes=$_.Length;sha256=(Get-FileHash -LiteralPath $_.FullName).Hash} })
    Write-EvidenceJson (Join-Path $dir 'evidence-manifest.json') ([ordered]@{schemaVersion=1;profileId=$ProfileId;collectorCommit=$commit;upstreamCommit=$first.upstreamCommit;matrixSha256=$hash;runId=$first.runId;repeatRunId=$second.runId;files=$entries})
    $null=Assert-ProfilePackage $dir $ProfileId
    Write-Host "PHASE $phase COLLECTION PASS - $ProfileId, 188 records, repeat stable, 9 hashed files; execution NOT_TESTED."
    Write-Host "Package: $dir"
} catch {
    Write-Warning "Collection failed; incomplete package retained for diagnosis: $dir"
    throw
}
