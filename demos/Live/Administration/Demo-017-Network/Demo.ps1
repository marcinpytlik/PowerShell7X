#Requires -Version 7.6
[CmdletBinding()]
param([switch]$PassThru)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$Addresses = @([Net.Dns]::GetHostAddresses('localhost') | ForEach-Object { $_.IPAddressToString })
$Ping = [Net.NetworkInformation.Ping]::new()
try {
    $Reply = $Ping.Send('127.0.0.1', 2000)
    $Icmp = [pscustomobject]@{ Status = [string]$Reply.Status; LatencyMs = $Reply.RoundtripTime }
}
finally { $Ping.Dispose() }

function Test-LabTcp {
    param([int]$Port)
    $Client = [Net.Sockets.TcpClient]::new()
    $Watch = [Diagnostics.Stopwatch]::StartNew()
    $Connected = $false
    $SocketError = $null
    try {
        $Client.Connect([Net.IPAddress]::Loopback, $Port)
        $Connected = $true
    }
    catch {
        $Cause = $_.Exception
        while ($null -ne $Cause -and $Cause -isnot [Net.Sockets.SocketException]) { $Cause = $Cause.InnerException }
        if ($null -eq $Cause) { throw }
        $SocketError = [string]$Cause.SocketErrorCode
    }
    finally { $Watch.Stop(); $Client.Dispose() }
    [pscustomobject]@{ Port = $Port; Connected = $Connected; SocketError = $SocketError; DurationMs = $Watch.Elapsed.TotalMilliseconds }
}

# Bind the negative-test socket without listening, reserving its port.
$Negative = [Net.Sockets.Socket]::new([Net.Sockets.AddressFamily]::InterNetwork, [Net.Sockets.SocketType]::Stream, [Net.Sockets.ProtocolType]::Tcp)
$Listener = $null
try {
    $Negative.ExclusiveAddressUse = $true
    $Negative.Bind([Net.IPEndPoint]::new([Net.IPAddress]::Loopback, 0))
    $Listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
    $Listener.Start()
    $Open = Test-LabTcp -Port $Listener.LocalEndpoint.Port
    $Closed = Test-LabTcp -Port $Negative.LocalEndPoint.Port
}
finally {
    if ($null -ne $Listener) { $Listener.Stop() }
    $Negative.Dispose()
}
if (-not $Open.Connected -or $Closed.Connected -or $Closed.SocketError -ne 'ConnectionRefused') {
    throw 'Unexpected loopback TCP outcome'
}
$Report = [pscustomobject]@{ Addresses = $Addresses; ICMP = $Icmp; Open = $Open; Closed = $Closed }
if ($PassThru) { return $Report }
Write-Host '=== NAME RESOLUTION: localhost ==='
$Addresses | Out-Host
Write-Host '=== ICMP ==='
$Icmp | Format-Table | Out-Host
Write-Host '=== TCP: OPEN / CLOSED ==='
@($Open; $Closed) | Format-Table -AutoSize | Out-Host
