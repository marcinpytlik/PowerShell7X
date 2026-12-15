function Get-SqlManiakSpnInventory {
    <#
    .SYNOPSIS
    Reads explicitly selected directory accounts or projects offline records.
    .DESCRIPTION
    Live reads use current Windows credentials, an explicit DC and search
    base. No attribute changes or forest-wide searches are performed.
    #>
    [CmdletBinding(DefaultParameterSetName = 'Offline')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Live')]
        [ValidateCount(1,100)]
        [ValidateNotNullOrEmpty()]
        [string[]] $Account,

        [Parameter(Mandatory, ParameterSetName = 'Live')]
        [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9.-]*$')]
        [string] $Server,

        [Parameter(Mandatory, ParameterSetName = 'Live')]
        [ValidateNotNullOrEmpty()]
        [string] $SearchBase,

        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName = 'Offline')]
        [ValidateNotNull()]
        [psobject[]] $InputObject
    )

    begin {
        $liveInitialized = $false
    }

    process {
        if ($PSCmdlet.ParameterSetName -eq 'Offline') {
            foreach ($record in $InputObject) {
                New-SpnInventorySnapshot -Record $record -Source 'OfflineRecord'
            }
        }
        else {
            if (-not $liveInitialized) {
                if (-not $IsWindows) { throw 'Live AD reads require Windows and RSAT ActiveDirectory.' }
                if ([string]::IsNullOrWhiteSpace($SearchBase)) { throw 'SearchBase must not be blank.' }
                Import-Module ActiveDirectory -ErrorAction Stop
                $properties = @(
                    'sAMAccountName', 'servicePrincipalName', 'userAccountControl',
                    'msDS-AllowedToDelegateTo', 'msDS-AllowedToActOnBehalfOfOtherIdentity'
                )
                $liveInitialized = $true
            }
            foreach ($name in $Account) {
                if ([string]::IsNullOrWhiteSpace($name)) {
                    throw 'Account must not be blank.'
                }

                # RFC4515 filter escaping, exact sAMAccountName equality.
                $escaped = $name.Replace('\','\5c').Replace('*','\2a')
                $escaped = $escaped.Replace('(','\28').Replace(')','\29').Replace([string][char]0,'\00')
                $filter = "(&(sAMAccountName=$escaped)(|(objectClass=user)(objectClass=computer)(objectClass=msDS-GroupManagedServiceAccount)(objectClass=msDS-ManagedServiceAccount)))"
                $context = @{
                    RequestedAccount = $name
                    Source = 'ActiveDirectory'
                    Server = $Server
                    SearchBase = $SearchBase
                }

                try {
                    $records = @(ActiveDirectory\Get-ADObject -LDAPFilter $filter -Server $Server `
                        -SearchBase $SearchBase -SearchScope Subtree -ResultSetSize 2 `
                        -Properties $properties -ErrorAction Stop)
                }
                catch {
                    # Error categories can be provider-dependent; preserve
                    # the uncertainty without echoing raw exception details.
                    $reason = if ($_.CategoryInfo.Category -eq 'PermissionDenied') {
                        'AccessDenied'
                    } else { 'DirectoryReadFailed' }
                    New-SpnInventorySnapshot @context -ReadStatus 'Error' -Reason $reason
                    continue
                }

                if ($records.Count -eq 1) {
                    New-SpnInventorySnapshot @context -Record $records[0]
                }
                elseif ($records.Count -eq 0) {
                    New-SpnInventorySnapshot @context -ReadStatus 'Unknown' -Reason 'NoVisibleMatch'
                }
                else {
                    New-SpnInventorySnapshot @context -ReadStatus 'Unknown' -Reason 'AmbiguousMatch'
                }
            }
        }
    }
}
