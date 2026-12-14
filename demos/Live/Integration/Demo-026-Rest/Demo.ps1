#Requires -Version 7.6
[CmdletBinding()]
param([switch]$PassThru)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not (Get-Command Start-ThreadJob -ErrorAction SilentlyContinue)) { throw 'Start-ThreadJob required' }
$Listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
$Job = $null
try {
    $Listener.Start()
    $Port = $Listener.LocalEndpoint.Port
    $Job = Start-ThreadJob -ArgumentList $Listener -ScriptBlock {
        param($Server)
        $ErrorActionPreference = 'Stop'
        foreach ($Request in 1..4) {
            $Client = $Server.AcceptTcpClient()
            try {
                $Stream = $Client.GetStream()
                $Stream.ReadTimeout = 5000
                $Reader = [IO.StreamReader]::new($Stream)
                $First = $Reader.ReadLine()
                do { $Line = $Reader.ReadLine() } while ($Line)
                $Route = ($First -split ' ')[1]
                switch ($Route) {
                    '/health' { $Code = '200 OK'; $Body = '{"status":"healthy","value":42}' }
                    '/failure' { $Code = '500 Internal Server Error'; $Body = '{"status":"error"}' }
                    default { $Code = '404 Not Found'; $Body = '{"status":"missing"}' }
                }
                $BodyBytes = [Text.Encoding]::UTF8.GetBytes($Body)
                $Header = "HTTP/1.1 $Code`r`nContent-Type: application/json; charset=utf-8`r`nContent-Length: $($BodyBytes.Length)`r`nConnection: close`r`n`r`n"
                $HeaderBytes = [Text.Encoding]::ASCII.GetBytes($Header)
                $Stream.Write($HeaderBytes,0,$HeaderBytes.Length)
                $Stream.Write($BodyBytes,0,$BodyBytes.Length)
                $Stream.Flush()
            }
            finally { $Client.Dispose() }
        }
    }
    $Base = "http://127.0.0.1:$Port"
    $Rows = @(foreach ($Case in @(
        @{ Route = '/health'; Code = 200; BodyStatus = 'healthy' }
        @{ Route = '/missing'; Code = 404; BodyStatus = 'missing' }
        @{ Route = '/failure'; Code = 500; BodyStatus = 'error' }
    )) {
        $Code = $null
        $Body = Invoke-RestMethod -Uri ($Base + $Case.Route) -NoProxy -TimeoutSec 10 -MaximumRetryCount 0 -SkipHttpErrorCheck -StatusCodeVariable Code
        $Valid = ([int]$Code -eq $Case.Code -and $Body.status -eq $Case.BodyStatus)
        if ($Case.Code -eq 200) { $Valid = $Valid -and $Body.value -eq 42 }
        if (-not $Valid) { throw "Unexpected HTTP response for $($Case.Route)" }
        [pscustomobject]@{ Route = $Case.Route; HttpStatus = [int]$Code; BodyStatus = $Body.status; Verified = $true }
    })
    $Caught = $false
    try { Invoke-RestMethod -Uri "$Base/failure" -NoProxy -TimeoutSec 10 -MaximumRetryCount 0 | Out-Null }
    catch {
        if ($null -eq $_.Exception.Response -or [int]$_.Exception.Response.StatusCode -ne 500) { throw }
        $Caught = $true
    }
    if (-not $Caught) { throw 'Expected terminating HTTP error' }
    $null = Wait-Job -Job $Job -Timeout 10
    if ($Job.State -ne 'Completed') { throw "HTTP worker state: $($Job.State)" }
    Receive-Job -Job $Job -ErrorAction Stop | Out-Null
}
finally {
    $Listener.Stop()
    if ($null -ne $Job) { Remove-Job -Job $Job -Force }
}
$Report = [pscustomobject]@{ Responses = $Rows; Http500Caught = $Caught; WorkerRemoved = ($null -eq (Get-Job -InstanceId $Job.InstanceId -ErrorAction SilentlyContinue)) }
if ($PassThru) { return $Report }
$Rows | Format-Table -AutoSize | Out-Host
Write-Host "HTTP 500 caught: $Caught; worker removed: $($Report.WorkerRemoved)"
