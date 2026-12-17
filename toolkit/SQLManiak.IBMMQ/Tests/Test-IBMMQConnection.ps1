#Requires -Version 7.6
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$module = Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'SQLManiak.IBMMQ.psd1') -Force -PassThru
function Assert([bool]$Condition,[string]$Label) {
    if (-not $Condition) { throw "FAILED: $Label" }
    Write-Output "PASS: $Label"
}
function Reject([scriptblock]$Action,[string]$Pattern,[string]$Label) {
    $caught=$false
    try { & $Action | Out-Null }
    catch {
        if ($_.Exception.Message -notmatch $Pattern) { throw }
        $caught=$true
    }
    Assert $caught $Label
}
$cred = [pscredential]::new('app',(ConvertTo-SecureString 'synthetic-only' -AsPlainText -Force))
$lab = @{HostName='127.0.0.1';Port=15444;QueueManager='SQLMANIAK.QM';Channel='DEV.APP.SVRCONN';Credential=$cred;Security='InsecureLoopback'}
$remote = $lab.Clone()
$remote.HostName = 'mq.example.test'
Reject { Connect-IBMMQ @remote } 'literal 127.0.0.1' 'remote cleartext rejected'
$badPort = $lab.Clone(); $badPort.Port = 65536
Reject { Connect-IBMMQ @badPort } 'Port' 'invalid port rejected'
$badHost = $lab.Clone(); $badHost.HostName = '127.0.0.1(1414),remote'
Reject { Connect-IBMMQ @badHost } 'HostName' 'endpoint list rejected'
$tls = $remote.Clone(); $tls.Security='TLS'
Reject { Connect-IBMMQ @tls } 'TLS requires' 'TLS missing options'
$tls.TlsCipherSpec='TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256'; $tls.TlsPeerName='CN=*'
Reject { Connect-IBMMQ @tls } 'literal CN-first' 'wildcard peer rejected'
$tls.TlsPeerName='CN=qm.example.test,O=Lab'
$badTls=$tls.Clone(); $badTls.TlsCipherSpec='TLS_RSA_WITH_3DES_EDE_CBC_SHA'
Reject { Connect-IBMMQ @badTls } 'TlsCipherSpec' 'weak cipher rejected'
$both=$lab.Clone(); $both.TlsPeerName='CN=lab'
Reject { Connect-IBMMQ @both } 'cannot be used' 'mixed mode rejected'
$before=[Environment]::GetEnvironmentVariable('MQSERVER','Process')
try {
    [Environment]::SetEnvironmentVariable('MQSERVER','synthetic','Process')
    Reject { Connect-IBMMQ @lab } 'Ambient MQ' 'ambient override rejected'
}
finally { [Environment]::SetEnvironmentVariable('MQSERVER',$before,'Process') }

# Mock constants only within module; no vendor assembly and no network.
& $module {
    function script:Get-MqConstant([string]$Name) { $Name }
    $script:MockFail = $false
    $script:MockCloseFail = $false
    $script:MockCalls = 0
    function script:New-MqNativeConnection {
        param([hashtable]$Spec,[pscredential]$Credential)
        $script:MockCalls++
        if ($script:MockFail) { throw [InvalidOperationException]::new('synthetic-only secret') }
        $script:LastProperties = New-MqConnectionProperties -Spec $Spec
        $native = [pscustomobject]@{IsConnected=$true; FailClose=$script:MockCloseFail }
        $native | Add-Member ScriptMethod Disconnect {
            if ($this.FailClose) { throw 'synthetic-only secret' }
            $this.IsConnected=$false
        }
        $native
    }
}
try {
    $x=Connect-IBMMQ @lab
    Assert ($x.Status -eq 'Connected' -and $x.ConnectionId -is [guid]) 'connection DTO'
    Assert (-not ($x | ConvertTo-Json -Compress).Contains('synthetic-only')) 'no password in DTO'
    $p=& $module { $script:LastProperties }
    Assert ($p.HOST_NAME_PROPERTY -eq '127.0.0.1' -and $p.PORT_PROPERTY -is [int] -and
        $p.CHANNEL_PROPERTY -eq 'DEV.APP.SVRCONN' -and $p.TRANSPORT_PROPERTY -eq 'TRANSPORT_MQSERIES_MANAGED' -and
        $p.CONNECT_OPTIONS_PROPERTY -eq 'MQCNO_RECONNECT_DISABLED' -and $p.USE_MQCSP_AUTHENTICATION_PROPERTY -eq $true -and
        -not $p.ContainsKey('SSL_PEER_NAME_PROPERTY')) 'managed properties and no reconnect'
    $closed=Disconnect-IBMMQ -ConnectionId $x.ConnectionId
    Assert ($closed.Status -eq 'Disconnected') 'explicit disconnect'
    Reject { Disconnect-IBMMQ -ConnectionId $x.ConnectionId } 'Unknown or closed' 'double close rejected'
    $result=Test-IBMMQConnection @tls
    Assert ($result.Status -eq 'ConnectionTestPassed' -and $result.Cleanup -eq 'Disconnected') 'TLS test uses connect/disconnect'
    $p=& $module { $script:LastProperties }
    Assert ($p.SSL_CIPHER_SPEC_PROPERTY -eq $tls.TlsCipherSpec -and
        $p.SSL_PEER_NAME_PROPERTY -eq $tls.TlsPeerName -and $p.SSL_CERT_STORE_PROPERTY -eq '*USER') 'TLS property mapping'
    Assert ((& $module { $script:Connections.Count }) -eq 0) 'test leaves no handles'
    & $module { $script:MockFail=$true }
    Reject { Connect-IBMMQ @lab } '^MQ operation failed' 'constructor failure sanitized'
    Assert ((& $module { $script:Connections.Count }) -eq 0) 'failed connect leaves no handle'
    & $module { $script:MockFail=$false; $script:MockCloseFail=$true }
    $bad=Connect-IBMMQ @lab
    Reject { Disconnect-IBMMQ -ConnectionId $bad.ConnectionId } 'Disconnect failed for ID' 'failed close not successful'
    Assert ((& $module { $script:Connections.Count }) -eq 1) 'failed close keeps handle'
    & $module { param($id) $script:Connections[$id].FailClose=$false } $bad.ConnectionId
    Assert ((Disconnect-IBMMQ -ConnectionId $bad.ConnectionId).Status -eq 'Disconnected') 'explicit retry closes retained handle'
    Assert (@([AppDomain]::CurrentDomain.GetAssemblies() | Where-Object { $_.GetName().Name -ieq 'amqmdnetstd' }).Count -eq 0) 'no IBM assembly loaded'
}
finally { Remove-Module SQLManiak.IBMMQ -Force }
Write-Output 'IBMMQ-02 OFFLINE: PASS (synthetic transport only)'
