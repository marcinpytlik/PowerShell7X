#Requires -Version 7.6
$ErrorActionPreference='Stop'
$catalog=@(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'catalog.json') -Raw | ConvertFrom-Json)
if ($catalog.Count -ne 30 -or @($catalog.id | Sort-Object -Unique).Count -ne 30) { throw 'Invalid catalog' }
foreach ($demo in $catalog) {
    $path=Join-Path $PSScriptRoot $demo.path
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing $path" }
    if (-not (Test-Path -LiteralPath (Join-Path (Split-Path $path) 'README.md'))) { throw "Missing guide: $path" }
}
$files=@(Get-ChildItem -LiteralPath $PSScriptRoot -Recurse -File -Filter '*.ps1')
foreach ($file in $files) {
    $tokens=$null; $errors=$null
    [void][System.Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$tokens,[ref]$errors)
    if ($errors.Count) { throw "$($file.FullName): $($errors.Message -join '; ')" }
}
"PASS: catalog and syntax ($($files.Count) scripts); execution not tested."
