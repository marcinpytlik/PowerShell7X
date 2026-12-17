#Requires -Version 7.6
Set-StrictMode -Version Latest
$script:ClientAssembly = $null

function Get-IBMMQClientInfo {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $LiteralPath
    )

    $item = Get-Item -LiteralPath $LiteralPath -ErrorAction Stop
    if ($item -isnot [System.IO.FileInfo] -or $item.Name -ine 'amqmdnetstd.dll') {
        throw 'Expected a file named amqmdnetstd.dll.'
    }

    try {
        # Reads manifest identity; does not load the target into the runtime.
        $identity = [System.Reflection.AssemblyName]::GetAssemblyName($item.FullName)
    }
    catch {
        throw "Cannot read managed assembly identity: $($_.Exception.Message)"
    }
    if ($identity.Name -ine 'amqmdnetstd') {
        throw 'Unexpected assembly identity; expected amqmdnetstd.'
    }

    $version = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($item.FullName)
    [pscustomobject]@{
        Path              = $item.FullName
        Length            = $item.Length
        AssemblyName      = $identity.FullName
        AssemblyVersion   = $identity.Version.ToString()
        FileVersion       = $version.FileVersion
        ProductVersion    = $version.ProductVersion
        SHA256            = (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256 -ErrorAction Stop).Hash
        PowerShellVersion = $PSVersionTable.PSVersion.ToString()
        Runtime           = [System.Runtime.InteropServices.RuntimeInformation]::FrameworkDescription
        Architecture      = [System.Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString()
        Status            = 'MetadataRead'
        VendorSupport     = 'NotVerified'
    }
}

function Import-IBMMQLibrary {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $LiteralPath,

        [Parameter(Mandatory)]
        [ValidatePattern('^[0-9a-fA-F]{64}$')]
        [string] $ExpectedSHA256
    )

    $info = Get-IBMMQClientInfo -LiteralPath $LiteralPath
    if ($info.SHA256 -ine $ExpectedSHA256) {
        throw 'IBM MQ client SHA256 mismatch.'
    }

    $alreadyLoaded = @([AppDomain]::CurrentDomain.GetAssemblies() |
        Where-Object { $_.GetName().Name -ieq 'amqmdnetstd' })
    if ($alreadyLoaded.Count -gt 0) {
        throw 'IBM MQ client is already loaded. Start a fresh pwsh -NoProfile process.'
    }

    # Explicit, trusted DLL only. Loading is process-local and cannot be undone
    # by Remove-Module. Dependencies must be available to the loader.
    $assembly = [System.Runtime.Loader.AssemblyLoadContext]::Default.LoadFromAssemblyPath($info.Path)
    if ($assembly.Location -cne $info.Path -and
        (-not $IsWindows -or $assembly.Location -ine $info.Path)) {
        throw 'Loaded assembly location differs from requested path. Close this process.'
    }

    $typeNames = @(
        'IBM.WMQ.MQQueueManager'
        'IBM.WMQ.MQQueue'
        'IBM.WMQ.MQMessage'
        'IBM.WMQ.MQPutMessageOptions'
        'IBM.WMQ.MQC'
    )
    foreach ($name in $typeNames) {
        [void] $assembly.GetType($name, $true, $false)
    }

    $script:ClientAssembly = $assembly
    [pscustomobject]@{
        Path              = $assembly.Location
        AssemblyName      = $assembly.FullName
        SHA256            = $info.SHA256
        RequiredTypes     = $typeNames
        PowerShellVersion = $info.PowerShellVersion
        Runtime           = $info.Runtime
        Status            = 'TypesResolved'
        Connectivity      = 'NotTested'
        VendorSupport     = 'NotVerified'
    }
}

. (Join-Path $PSScriptRoot 'Connection.ps1')
Export-ModuleMember -Function Get-IBMMQClientInfo, Import-IBMMQLibrary, Connect-IBMMQ, Disconnect-IBMMQ, Test-IBMMQConnection
