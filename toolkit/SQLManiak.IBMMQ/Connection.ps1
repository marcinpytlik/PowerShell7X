# Private state: never expose native MQ handles or credentials.
$script:Connections = @{}

function Assert-MqConnectionPolicy {
    param([string]$HostName, [string]$Security, [string]$TlsCipherSpec, [string]$TlsPeerName)
    if ([uri]::CheckHostName($HostName) -eq [UriHostNameType]::Unknown) {
        throw 'Invalid host name.'
    }
    if ($Security -eq 'InsecureLoopback') {
        if ($HostName -cne '127.0.0.1') { throw 'InsecureLoopback requires literal 127.0.0.1.' }
        if ($TlsCipherSpec -or $TlsPeerName) { throw 'TLS parameters cannot be used with InsecureLoopback.' }
        return
    }
    if (-not $TlsCipherSpec -or [string]::IsNullOrWhiteSpace($TlsPeerName)) {
        throw 'TLS requires a supported CipherSpec and explicit server certificate DN.'
    }
    # Conservative preview: no wildcards, controls, escaped or quoted DN values.
    if ($TlsPeerName -notmatch '^CN=[A-Za-z0-9 ._-]+(,\s*[A-Za-z]+=[A-Za-z0-9 ._-]+)*$' -or
        $TlsPeerName.Length -gt 512) {
        throw 'TLS requires a literal CN-first DN without wildcards or escaped values.'
    }
}

function Get-MqConstant {
    param([string]$Name)
    if ($null -eq $script:ClientAssembly) {
        throw 'Run Import-IBMMQLibrary in this module session first.'
    }
    $field = $script:ClientAssembly.GetType('IBM.WMQ.MQC', $true, $false).GetField($Name)
    if ($null -eq $field) { throw "Required MQ constant unavailable: $Name" }
    $field.GetValue($null)
}

function New-MqConnectionProperties {
    param([hashtable]$Spec)
    $keys = @{
        TRANSPORT_PROPERTY = (Get-MqConstant 'TRANSPORT_MQSERIES_MANAGED')
        HOST_NAME_PROPERTY = $Spec.HostName
        PORT_PROPERTY = [int]$Spec.Port
        CHANNEL_PROPERTY = $Spec.Channel
        CONNECT_OPTIONS_PROPERTY = (Get-MqConstant 'MQCNO_RECONNECT_DISABLED')
        USE_MQCSP_AUTHENTICATION_PROPERTY = $true
    }
    if ($Spec.Security -eq 'TLS') {
        $keys.SSL_CIPHER_SPEC_PROPERTY = $Spec.TlsCipherSpec
        $keys.SSL_PEER_NAME_PROPERTY = $Spec.TlsPeerName
        $keys.SSL_CERT_STORE_PROPERTY = $Spec.CertificateStore
    }
    $actual = @{}
    foreach ($key in $keys.Keys) { $actual.Add((Get-MqConstant $key), $keys[$key]) }
    return $actual
}

function New-MqNativeConnection {
    param([hashtable]$Spec, [pscredential]$Credential)
    if ($null -eq $script:ClientAssembly) {
        throw 'Run Import-IBMMQLibrary in this module session first.'
    }
    $props = New-MqConnectionProperties -Spec $Spec
    $userKey = Get-MqConstant 'USER_ID_PROPERTY'
    $passwordKey = Get-MqConstant 'PASSWORD_PROPERTY'
    try {
        $props.Add($userKey, $Credential.UserName)
        $props.Add($passwordKey, $Credential.GetNetworkCredential().Password)
        $type = $script:ClientAssembly.GetType('IBM.WMQ.MQQueueManager', $true, $false)
        # Exact constructor; no static MQEnvironment mutation.
        $ctor = $type.GetConstructor([type[]]@([string],[hashtable]))
        if ($null -eq $ctor) { throw 'Required MQQueueManager constructor unavailable.' }
        $ctor.Invoke([object[]]@($Spec.QueueManager, $props))
    }
    finally {
        $props.Clear()
    }
}

function Get-MqFailureText {
    param([System.Exception]$Exception)
    $current = $Exception
    while ($null -ne $current) {
        if ($current.GetType().FullName -eq 'IBM.WMQ.MQException') {
            return ('MQ failure: CompletionCode={0}; ReasonCode={1}' -f $current.CompletionCode,$current.ReasonCode)
        }
        $current = $current.InnerException
    }
    return ('MQ operation failed ({0}).' -f $Exception.GetType().Name)
}

function Connect-IBMMQ {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9.-]{0,252}$')][string]$HostName,
        [Parameter(Mandatory)][ValidateRange(1,65535)][int]$Port,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9._%-]{1,48}$')][string]$QueueManager,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9._%-]{1,20}$')][string]$Channel,
        [Parameter(Mandatory)][ValidateNotNull()][pscredential]$Credential,
        [ValidateSet('TLS','InsecureLoopback')][string]$Security = 'TLS',
        [ValidateSet('TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256','TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384')][string]$TlsCipherSpec,
        [string]$TlsPeerName,
        [ValidateSet('*USER','*SYSTEM')][string]$CertificateStore = '*USER'
    )
    $ErrorActionPreference = 'Stop'
    Assert-MqConnectionPolicy -HostName $HostName -Security $Security -TlsCipherSpec $TlsCipherSpec -TlsPeerName $TlsPeerName
    if ([string]::IsNullOrWhiteSpace($Credential.UserName) -or $Credential.Password.Length -eq 0) {
        throw 'A nonempty user name and password are required.'
    }
    # Refuse ambient settings that could redirect connections; fresh dedicated process only.
    foreach ($name in 'MQSERVER','MQCHLLIB','MQCHLTAB','MQCCDTURL','MQCLNTCF','MQSSLKEYR') {
        if ([Environment]::GetEnvironmentVariable($name,'Process')) {
            throw "Ambient MQ configuration is not supported: $name"
        }
    }
    $spec = @{
        HostName=$HostName; Port=$Port; QueueManager=$QueueManager; Channel=$Channel
        Security=$Security; TlsCipherSpec=$TlsCipherSpec; TlsPeerName=$TlsPeerName; CertificateStore=$CertificateStore
    }
    $native = $null
    try {
        $native = New-MqNativeConnection -Spec $spec -Credential $Credential
        if ($null -eq $native -or -not $native.IsConnected) { throw 'MQ constructor did not establish connection.' }
    }
    catch {
        if ($null -ne $native) {
            try { $native.Disconnect() } catch { Write-Warning 'MQ cleanup failed; close this dedicated process.' }
        }
        throw (Get-MqFailureText -Exception $_.Exception)
    }
    $id = [guid]::NewGuid()
    $script:Connections.Add($id, $native)
    [pscustomobject]@{
        ConnectionId=$id; QueueManager=$QueueManager; HostName=$HostName; Port=$Port
        Channel=$Channel; Security=$Security; Status='Connected'
        ConnectedUtc=[datetimeoffset]::UtcNow
    }
}

function Disconnect-IBMMQ {
    [CmdletBinding()]
    param([Parameter(Mandatory)][guid]$ConnectionId)
    $ErrorActionPreference = 'Stop'
    if (-not $script:Connections.ContainsKey($ConnectionId)) { throw 'Unknown or closed MQ connection ID.' }
    $native = $script:Connections[$ConnectionId]
    try {
        $native.Disconnect()
        if ($native.IsConnected) { throw 'MQ still reports a connected state.' }
    }
    catch {
        # Keep the handle for explicit retry; don't report successful closure.
        throw ("Disconnect failed for ID $ConnectionId. Close this process if cleanup cannot be confirmed. " + (Get-MqFailureText -Exception $_.Exception))
    }
    $script:Connections.Remove($ConnectionId)
    [pscustomobject]@{ ConnectionId=$ConnectionId; Status='Disconnected' }
}

function Test-IBMMQConnection {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9.-]{0,252}$')][string]$HostName,
        [Parameter(Mandatory)][ValidateRange(1,65535)][int]$Port,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9._%-]{1,48}$')][string]$QueueManager,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9._%-]{1,20}$')][string]$Channel,
        [Parameter(Mandatory)][ValidateNotNull()][pscredential]$Credential,
        [ValidateSet('TLS','InsecureLoopback')][string]$Security = 'TLS',
        [ValidateSet('TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256','TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384')][string]$TlsCipherSpec,
        [string]$TlsPeerName,
        [ValidateSet('*USER','*SYSTEM')][string]$CertificateStore = '*USER'
    )
    $ErrorActionPreference = 'Stop'
    $watch = [Diagnostics.Stopwatch]::StartNew()
    $connection = Connect-IBMMQ @PSBoundParameters
    $closed = Disconnect-IBMMQ -ConnectionId $connection.ConnectionId
    $watch.Stop()
    [pscustomobject]@{
        QueueManager=$connection.QueueManager; HostName=$connection.HostName; Port=$connection.Port
        Channel=$connection.Channel; Security=$connection.Security
        Status='ConnectionTestPassed'; Cleanup=$closed.Status; DurationMs=$watch.ElapsedMilliseconds
        MessageOperations='NotTested'
    }
}

$ExecutionContext.SessionState.Module.OnRemove = {
    foreach ($id in @($script:Connections.Keys)) {
        try { Disconnect-IBMMQ -ConnectionId $id | Out-Null }
        catch { Write-Warning 'MQ cleanup not confirmed during module removal; close the dedicated process.' }
    }
}
