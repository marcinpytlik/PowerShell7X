function ConvertFrom-SqlManiakSpn {
    <#
    .SYNOPSIS
    Parses a supported SPN shape without querying AD or the network.
    .DESCRIPTION
    Preserves the original value and reports unsupported input explicitly.
    Parsed is a syntactic observation, not proof of registration or activity.
    .EXAMPLE
    'MSSQLSvc/sql.example.test:1520' | ConvertFrom-SqlManiakSpn
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [AllowEmptyString()]
        [string] $Spn
    )

    process {
        $result = [ordered]@{
            SchemaVersion = 1
            RawSpn        = $Spn
            ParseStatus   = 'Unsupported'
            Reason        = 'UnsupportedShape'
            ServiceClass  = $null
            HostName      = $null
            Port          = $null
            InstanceName  = $null
            ServiceName   = $null
        }

        # Conservative subset: 2 or 3 nonempty components, conventional
        # ASCII host names, optional numeric port or instance suffix.
        $pattern = '\A(?<class>[^/\s:]+?)/(?<host>[A-Za-z0-9_][A-Za-z0-9_.-]*)(?::(?<suffix>[^/\s:]+))?(?:/(?<service>[^/\s]+))?\z'
        $match = [regex]::Match($Spn, $pattern)

        if ($match.Success) {
            $result.ServiceClass = $match.Groups['class'].Value
            $result.HostName = $match.Groups['host'].Value
            if ($match.Groups['service'].Success) {
                $result.ServiceName = $match.Groups['service'].Value
            }

            $result.ParseStatus = 'Parsed'
            $result.Reason = $null

            if ($match.Groups['suffix'].Success) {
                $suffix = $match.Groups['suffix'].Value
                if ($suffix -cmatch '\A[0-9]+\z') {
                    [int] $port = 0
                    if ([int]::TryParse($suffix, [ref] $port) -and
                        $port -ge 1 -and $port -le 65535) {
                        $result.Port = $port
                    }
                    else {
                        $result.ParseStatus = 'Unsupported'
                        $result.Reason = 'PortOutOfRange'
                    }
                }
                else {
                    $result.InstanceName = $suffix
                }
            }
        }

        [pscustomobject] $result
    }
}
