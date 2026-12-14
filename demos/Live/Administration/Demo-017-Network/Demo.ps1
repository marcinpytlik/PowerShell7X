#Requires -Version 7.6
<#
.SYNOPSIS
    Porównaj DNS, ICMP i TCP na loopback; pokaż otwarty port bez internetu.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
[Net.Dns]::GetHostAddresses('localhost')
Test-Connection -TargetName 127.0.0.1 -Count 1 -ErrorAction SilentlyContinue
$listener=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0)
try {
    $listener.Start()
    $port=$listener.LocalEndpoint.Port
    Test-Connection -TargetName 127.0.0.1 -TcpPort $port -Count 1
} finally { $listener.Stop() }
