#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Address = [Net.IPAddress]::Loopback
$Listener = [Net.Sockets.TcpListener]::new($Address,0)
$Closed = [Net.Sockets.Socket]::new([Net.Sockets.AddressFamily]::InterNetwork,[Net.Sockets.SocketType]::Stream,[Net.Sockets.ProtocolType]::Tcp)
$Ping = [Net.NetworkInformation.Ping]::new()
function Test-LabPort([int]$Port) {
    $Client = [Net.Sockets.TcpClient]::new()
    try {
        $Client.Connect($Address,$Port)
        'PASS'
    } catch {
        $e=$_.Exception
        while ($null -ne $e -and $e -isnot [Net.Sockets.SocketException]) { $e=$e.InnerException }
        if ($null -eq $e) { throw }
        [string]$e.SocketErrorCode
    } finally { $Client.Dispose() }
}
try {
    $Closed.ExclusiveAddressUse=$true
    $Closed.Bind([Net.IPEndPoint]::new($Address,0))
    $Listener.Start()
    $OpenResult=Test-LabPort $Listener.LocalEndpoint.Port
    $ClosedResult=Test-LabPort $Closed.LocalEndPoint.Port
    $Icmp=try { [string]$Ping.Send($Address,2000).Status } catch { 'UNKNOWN' }
    $Dns=@([Net.Dns]::GetHostAddresses('localhost') | ForEach-Object IPAddressToString)
    if ($OpenResult -ne 'PASS' -or $ClosedResult -ne 'ConnectionRefused') { throw 'Unexpected TCP fixture result' }
    [pscustomobject]@{Dns=$Dns -join ', ';ICMP=$Icmp;Open=$OpenResult;Closed=$ClosedResult;Application='NOT_TESTED'}
} finally { $Ping.Dispose(); $Listener.Stop(); $Closed.Dispose() }
Write-Host 'DEMO 033: PASS'
