#Requires -Version 7.4
[CmdletBinding()]
param()

$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Test-WU04B.ps1')
$root=Split-Path $PSScriptRoot -Parent
$manifest=Test-ModuleManifest -Path (Join-Path $root 'SQLManiak.Windows.UpdateAudit.psd1')
if ($manifest.Version -ne [version]'1.0.0' -or $manifest.PrivateData.PSData.Prerelease -ne 'preview') {throw 'Unexpected preview version.'}
$doc=Join-Path $root 'docs/SQLManiak_Windows_UpdateAudit_Podrecznik_Administratora.docx'
if (-not (Test-Path -LiteralPath $doc -PathType Leaf)) {throw 'Administrator handbook missing.'}
$zip=[IO.Compression.ZipFile]::OpenRead($doc)
try {
    if ($null -eq $zip.GetEntry('word/document.xml') -or $null -eq $zip.GetEntry('[Content_Types].xml')) {throw 'Invalid DOCX structure.'}
} finally {$zip.Dispose()}
$directory=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($directory)
$demo=Join-Path $root 'Demos/Invoke-WindowsUpdateAuditDemo.ps1'
try {
    & $demo -OutputDirectory $directory -WhatIf | Out-Null
    if (@(Get-ChildItem -LiteralPath $directory -File).Count -ne 0) {throw 'Demo WhatIf created artifacts.'}
    $result=& $demo -OutputDirectory $directory
    if (-not $result.Synthetic -or @(Get-ChildItem -LiteralPath $directory -File).Count -ne 3) {throw 'Demo artifacts missing.'}
    foreach ($status in 'Compliant','NonCompliant','Unknown') {
        if (@($result.Compliance | Where-Object ComplianceStatus -eq $status).Count -ne 1) {throw "Unexpected synthetic result: $status"}
    }
    if (@($result.Pairs | Where-Object { $_.Source -eq 'Pair' -and $_.ValueB -eq 'TargetNotCollected' }).Count -ne 2) {throw 'Missing-node demo not preserved.'}
    if (@($result.Delta | Where-Object Change -eq 'BuildChanged').Count -ne 1) {throw 'Synthetic build delta missing.'}
    $html=Get-Content -LiteralPath $result.HtmlPath -Raw
    foreach ($section in 'SYNTHETIC-FCI','Baseline compliance','Supplied before/after delta','Declared FCI node comparison') {
        if (-not $html.Contains($section)) {throw "Training HTML missing section: $section"}
    }
    $hash=(Get-FileHash -LiteralPath $result.HtmlPath).Hash
    $refused=$false
    try {& $demo -OutputDirectory $directory | Out-Null} catch {$refused=$true}
    if (-not $refused -or (Get-FileHash -LiteralPath $result.HtmlPath).Hash -ne $hash) {throw 'Demo overwrite boundary failed.'}
} finally {Remove-Item -LiteralPath $directory -Recurse -Force}
Write-Output 'WU-04C: PASS (regression, preview manifest, DOCX package, synthetic lab, three statuses, FCI uncertainty, HTML and safe artifacts; live integration NOT RUN)'
