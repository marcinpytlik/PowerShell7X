#Requires -Version 7.6
<#
.SYNOPSIS
    Wykonaj testy funkcji na danych poprawnych i błędnych, bez instalowania modułu.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$lab = Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-' + [guid]::NewGuid())
[void](New-Item -ItemType Directory -Path $lab)
try {
    if (-not (Get-Module -ListAvailable Pester | Where-Object Version -ge ([version]'5.0'))) { throw 'Pester 5 required' }
    Import-Module Pester -MinimumVersion 5.0
    $test=Join-Path $lab 'Example.Tests.ps1'
    @'
    Describe 'Storage calculation' {
        It 'multiplies daily usage' { (25*30) | Should -Be 750 }
        It 'rejects invalid input' {
            { [int]::Parse('invalid') } | Should -Throw
        }
    }
    '@ | Set-Content -LiteralPath $test
    $result=Invoke-Pester -Path $test -PassThru -Output Detailed
    if ($result.FailedCount -gt 0) { throw 'Tests failed' }
} finally {
    Remove-Item -LiteralPath $lab -Recurse -Force
}
