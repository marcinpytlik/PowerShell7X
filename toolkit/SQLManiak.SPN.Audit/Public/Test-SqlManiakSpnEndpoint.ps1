function Test-SqlManiakSpnEndpoint {
    <#
    .SYNOPSIS
    Performs one opt-in TCP connect to an explicitly approved literal IP and port.
    .DESCRIPTION
    HostName is a correlation label only; no DNS lookup, login or payload.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9.-]{0,252}$')]
        [string] $HostName,
        [Parameter(Mandatory)]
        [string] $IPAddress,
        [Parameter(Mandatory)]
        [ValidateRange(1,65535)]
        [int] $Port,
        [ValidateRange(100,5000)]
        [int] $TimeoutMilliseconds = 1500,
        [switch] $Live
    )
    [System.Net.IPAddress] $target = $null
    if (-not [System.Net.IPAddress]::TryParse($IPAddress, [ref] $target)) {
        throw 'IPAddress must be a literal approved IP, not a DNS name.'
    }

    $details = [ordered]@{
        TargetIP = $target.ToString()
        Port = $Port
        TimeoutMilliseconds = $TimeoutMilliseconds
    }
    $context = @{ Kind = 'TCP'; HostName = $HostName; Source = 'TcpClient' }
    if (-not $Live) {
        New-SpnEvidenceObservation @context -Status NotRequested -Reason LiveOptInRequired -Details $details
        return
    }

    $client = $null
    $cts = $null
    $status = 'Error'
    $reason = 'ConnectFailed'
    try {
        $cts = [System.Threading.CancellationTokenSource]::new($TimeoutMilliseconds)
        $client = [System.Net.Sockets.TcpClient]::new($target.AddressFamily)
        $client.ConnectAsync($target, $Port, $cts.Token).AsTask().GetAwaiter().GetResult()
        $status = 'Observed'
        $reason = 'TcpConnected'
    }
    catch {
        $root = $_.Exception.GetBaseException()
        if ($root -is [System.OperationCanceledException]) {
            $status = 'Unknown'
            $reason = 'TimeoutOrCanceled'
        }
        elseif ($root -is [System.Net.Sockets.SocketException]) {
            switch ($root.SocketErrorCode) {
                'ConnectionRefused' { $status = 'NotObserved'; $reason = 'ConnectionRefused' }
                'TimedOut' { $status = 'Unknown'; $reason = 'TimeoutOrCanceled' }
            }
        }
    }
    finally {
        if ($null -ne $client) { $client.Dispose() }
        if ($null -ne $cts) { $cts.Dispose() }
    }
    New-SpnEvidenceObservation @context -Status $status -Reason $reason -Details $details
}
