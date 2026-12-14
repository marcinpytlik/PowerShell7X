#Requires -Version 7.6
[CmdletBinding()]
param([switch]$Preview, [switch]$PassThru)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if ($Preview -and $PassThru) { throw 'Preview is interactive; use it without PassThru' }
$Lab = Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-' + [guid]::NewGuid())
[void](New-Item -ItemType Directory -Path $Lab)
try {
    $File = Join-Path $Lab 'report.html'
    $Rows = @(Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 10 Name,Id,@{n='WorkingSetMiB';e={[Math]::Round($_.WorkingSet64 / 1MB,2)}})
    $Css = '<style>body{font-family:Segoe UI,sans-serif;background:#f4f6f9;color:#17233a;margin:32px}h1{color:#174a78}table{border-collapse:collapse;width:100%;background:white}th,td{text-align:left;padding:10px;border-bottom:1px solid #dce3eb}th{background:#174a78;color:white}tr:nth-child(even){background:#edf3f8}.note{color:#52657b}</style>'
    $Intro = "<h1>Process report</h1><p>Top $($Rows.Count) processes by working set</p><p class='note'>Local snapshot; working set is not private memory.</p>"
    $Html = $Rows | ConvertTo-Html -Title 'Process report' -Head ('<meta charset="utf-8" /><title>Process report</title>' + $Css) -PreContent $Intro -PostContent '<p class="note">SQLManiak | PowerShell Live Demo 027</p>'
    $Html | Set-Content -LiteralPath $File -Encoding utf8
    $Text = Get-Content -LiteralPath $File -Raw
    $Report = [pscustomobject]@{
        Rows = $Rows.Count
        Bytes = (Get-Item -LiteralPath $File).Length
        HasTable = $Text.Contains('<table>')
        HasUtf8 = $Text.Contains('<meta charset="utf-8" />')
        HasStyle = $Text.Contains('<style>')
        HasSummary = $Text.Contains('Process report')
    }
    if ($Report.Rows -lt 1 -or -not $Report.HasTable -or -not $Report.HasUtf8 -or -not $Report.HasStyle -or -not $Report.HasSummary) { throw 'HTML verification failed' }
    if ($Preview) {
        Invoke-Item -LiteralPath $File
        $null = Read-Host 'Press Enter to delete the temporary report'
    }
}
finally { Remove-Item -LiteralPath $Lab -Recurse -Force }
$Report | Add-Member -NotePropertyName CleanedUp -NotePropertyValue (-not (Test-Path -LiteralPath $Lab))
if ($PassThru) { return $Report }
$Report | Format-List | Out-Host
