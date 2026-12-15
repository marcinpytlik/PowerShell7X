#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$true
$Pwsh=Join-Path $PSHOME $(if($IsWindows){'pwsh.exe'}else{'pwsh'})
$Expected=@(33..52 | ForEach-Object { '{0:D3}' -f $_ })
$Scripts=@(Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot 'RealWorld'),(Join-Path $PSScriptRoot 'Incidents') -Recurse -File -Filter Demo.ps1 | Sort-Object { $_.Directory.Name })
$Ids=@($Scripts | ForEach-Object { $_.Directory.Name.Split('-')[1] })
if ($Scripts.Count -ne 20 -or @(Compare-Object $Expected $Ids).Count) { throw 'Invalid extension coverage' }
$Before=@(Get-ChildItem -LiteralPath ([IO.Path]::GetTempPath()) -Force | Where-Object Name -like 'SQLManiak-Demo-*' | Select-Object -ExpandProperty FullName)
foreach($s in $Scripts){
    foreach($f in 'README.md','INSTRUCTOR.md','EXPECTED-OUTPUT.md'){if(-not(Test-Path -LiteralPath (Join-Path $s.DirectoryName $f) -PathType Leaf)){throw "Missing documentation: $f"}}
    $tokens=$null;$errors=$null
    [void][Management.Automation.Language.Parser]::ParseFile($s.FullName,[ref]$tokens,[ref]$errors)
    if($errors.Count){throw "$($s.FullName): $($errors.Message -join '; ')"}
}
foreach($s in $Scripts){
    Write-Host "=== $($s.Directory.Name) ==="
    & $Pwsh -NoProfile -NonInteractive -File $s.FullName
    if($LASTEXITCODE -ne 0){throw "Execution failed: $($s.Directory.Name)"}
}
$After=@(Get-ChildItem -LiteralPath ([IO.Path]::GetTempPath()) -Force | Where-Object Name -like 'SQLManiak-Demo-*' | Select-Object -ExpandProperty FullName)
if((($Before|Sort-Object)-join "`n") -cne (($After|Sort-Object)-join "`n")){throw 'Temporary inventory changed'}
Write-Host 'REAL WORLD EXTENSIONS: 20/20 PASS' -ForegroundColor Green
