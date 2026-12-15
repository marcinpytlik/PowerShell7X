# Internal seams for deterministic provider tests. No public exports.
function Test-SpnWindowsPlatform {
    [CmdletBinding()]
    param()
    return $IsWindows
}

function Initialize-SpnReadProvider {
    [CmdletBinding()]
    param([ValidateSet('ActiveDirectory','DnsClient')][string] $Name)
    Import-Module -Name $Name -ErrorAction Stop
}

function Get-SpnDirectoryRecord {
    [CmdletBinding()]
    param(
        [string] $Filter,
        [string] $Server,
        [string] $SearchBase,
        [string[]] $Properties
    )
    ActiveDirectory\Get-ADObject -LDAPFilter $Filter -Server $Server -SearchBase $SearchBase -SearchScope Subtree -ResultSetSize 2 -Properties $Properties -ErrorAction Stop
}

function Get-SpnDnsAnswer {
    [CmdletBinding()]
    param([hashtable] $Query, [ValidateSet('A','AAAA')][string] $Type)
    DnsClient\Resolve-DnsName @Query -Type $Type
}

function Connect-SpnTcpEndpoint {
    [CmdletBinding()]
    param([System.Net.IPAddress] $Target, [int] $Port, [int] $TimeoutMilliseconds)
    $client = $null
    $cts = $null
    try {
        $cts = [System.Threading.CancellationTokenSource]::new($TimeoutMilliseconds)
        $client = [System.Net.Sockets.TcpClient]::new($Target.AddressFamily)
        $client.ConnectAsync($Target, $Port, $cts.Token).AsTask().GetAwaiter().GetResult()
    }
    finally {
        if ($null -ne $client) { $client.Dispose() }
        if ($null -ne $cts) { $cts.Dispose() }
    }
}
