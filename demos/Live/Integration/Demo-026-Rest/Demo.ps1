#Requires -Version 7.6
<#
.SYNOPSIS
    Uruchom lokalny serwer HTTP zwracający JSON; pokaż deserializację i status HTTP.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$listener=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0)
$job=$null
try {
    $listener.Start()
    $port=$listener.LocalEndpoint.Port
    $job=Start-ThreadJob -ArgumentList $listener -ScriptBlock {
        param($server)
        $client=$server.AcceptTcpClient()
        try {
            $stream=$client.GetStream()
            $stream.ReadTimeout=5000
            $reader=[IO.StreamReader]::new($stream)
            do { $line=$reader.ReadLine() } while ($line)
            $body='{"status":"healthy","value":42}'
            $response="HTTP/1.1 200 OK`r`nContent-Type: application/json`r`nContent-Length: $($body.Length)`r`nConnection: close`r`n`r`n$body"
            $bytes=[Text.Encoding]::ASCII.GetBytes($response)
            $stream.Write($bytes,0,$bytes.Length)
        } finally { $client.Dispose() }
    }
    Invoke-RestMethod -Uri "http://127.0.0.1:$port/" -NoProxy -TimeoutSec 10
    $job | Wait-Job -Timeout 10 | Out-Null
    Receive-Job -Job $job -ErrorAction Stop
} finally {
    $listener.Stop()
    if ($job) { Remove-Job -Job $job -Force }
}
