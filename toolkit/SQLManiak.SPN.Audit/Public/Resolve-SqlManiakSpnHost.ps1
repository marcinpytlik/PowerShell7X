function Resolve-SqlManiakSpnHost {
    <#
    .SYNOPSIS
    Observes DNS A/AAAA and answer CNAMEs for one explicitly approved FQDN.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9.-]{0,252}$')]
        [string] $HostName,

        [string] $DnsServer,
        [switch] $Live
    )

    $addresses = [System.Collections.Generic.List[string]]::new()
    $aliases = [System.Collections.Generic.List[object]]::new()
    $queries = [System.Collections.Generic.List[object]]::new()
    $details = [ordered]@{
        DnsServer = $DnsServer
        Addresses = @()
        Aliases = @()
        Queries = @()
        TimeoutPolicy = 'ProviderQuickTimeout'
    }
    $context = @{ Kind = 'DNS'; HostName = $HostName; Source = 'Resolve-DnsName' }
    if (-not $Live) {
        New-SpnEvidenceObservation @context -Status NotRequested -Reason LiveOptInRequired -Details $details
        return
    }

    # Short names may use search suffixes. Never silently guess a FQDN.
    $fqdn = $HostName.TrimEnd('.')
    if (-not $fqdn.Contains('.')) {
        New-SpnEvidenceObservation @context -Status Unknown -Reason ShortNameRequiresExplicitFqdn -Details $details
        return
    }
    if (-not (Test-SpnWindowsPlatform)) {
        New-SpnEvidenceObservation @context -Status Error -Reason DnsClientUnavailable -Details $details
        return
    }
    try { Initialize-SpnReadProvider -Name DnsClient }
    catch {
        New-SpnEvidenceObservation @context -Status Error -Reason DnsClientUnavailable -Details $details
        return
    }
    $params = @{
        Name = "$fqdn."
        DnsOnly = $true
        NoHostsFile = $true
        QuickTimeout = $true
        ErrorAction = 'Stop'
    }
    if (-not [string]::IsNullOrWhiteSpace($DnsServer)) { $params.Server = $DnsServer }

    foreach ($type in @('A','AAAA')) {
        try {
            $records = @(Get-SpnDnsAnswer -Query $params -Type $type)
            $answerCount = 0
            foreach ($record in $records) {
                if ([string] $record.Section -ne 'Answer') { continue }
                $ip = $record.PSObject.Properties['IPAddress']
                $alias = $record.PSObject.Properties['NameHost']
                if ($null -ne $ip -and -not [string]::IsNullOrEmpty([string] $ip.Value)) {
                    $addresses.Add([string] $ip.Value)
                    $answerCount++
                }
                elseif ($null -ne $alias -and [string] $record.Type -eq 'CNAME') {
                    $aliases.Add([pscustomobject]@{ Name = [string] $record.Name; Target = [string] $alias.Value })
                    $answerCount++
                }
            }
            $qStatus = if ($answerCount -gt 0) { 'Observed' } else { 'NotObserved' }
            $queries.Add([pscustomobject]@{ Type = $type; Status = $qStatus; Reason = $null })
        }
        catch {
            # No raw exception or authoritative nonexistence inference.
            $queries.Add([pscustomobject]@{ Type = $type; Status = 'Error'; Reason = 'DnsQueryFailed' })
        }
    }

    $details.Addresses = @($addresses | Sort-Object -Unique)
    $details.Aliases = @($aliases | Sort-Object Name, Target -Unique)
    $details.Queries = @($queries.ToArray())
    $observed = @($queries | Where-Object Status -eq 'Observed').Count
    $errors = @($queries | Where-Object Status -eq 'Error').Count
    if ($observed -gt 0) {
        $reason = if ($errors -gt 0) { 'PartialDnsQuery' } else { 'AnswerReturned' }
        New-SpnEvidenceObservation @context -Status Observed -Reason $reason -Details $details
    }
    elseif ($errors -gt 0) {
        New-SpnEvidenceObservation @context -Status Error -Reason DnsQueryFailed -Details $details
    }
    else {
        New-SpnEvidenceObservation @context -Status NotObserved -Reason NoAddressOrAliasAnswer -Details $details
    }
}
