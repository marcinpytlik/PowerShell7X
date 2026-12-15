function Export-SqlManiakSpnReport {
    <#
    .SYNOPSIS
    Exports classification rows to a new local HTML, CSV or JSON report.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [AllowEmptyCollection()][psobject[]] $Classification,
        [Parameter(Mandatory)][string] $Path,
        [Parameter(Mandatory)][ValidateSet('HTML','CSV','JSON')][string] $Format
    )

    begin {
        $rows = [System.Collections.Generic.List[object]]::new()
    }
    process {
        foreach ($row in $Classification) {
            if ($row.SchemaVersion -ne 4 -or $row.AdModificationAuthorized -isnot [bool] -or
                $row.AdModificationAuthorized -or $row.Decision -notin @('KEEP','INVESTIGATE','REMOVE-CANDIDATE')) {
                throw 'Expected valid non-authorizing SPN-04 classification.'
            }
            $rows.Add($row)
        }
    }
    end {
        $summary = [ordered]@{
            Total = $rows.Count
            Keep = @($rows | Where-Object Decision -eq 'KEEP').Count
            Investigate = @($rows | Where-Object Decision -eq 'INVESTIGATE').Count
            RemoveCandidates = @($rows | Where-Object Decision -eq 'REMOVE-CANDIDATE').Count
        }
        $flat = @(
            foreach ($row in $rows) {
                [pscustomobject][ordered]@{
                    AccountGuid = $row.AccountGuid
                    RawSpn = $row.RawSpn
                    HostName = $row.HostName
                    Port = $row.Port
                    Decision = $row.Decision
                    ReasonCode = $row.ReasonCode
                    EvidenceCount = $row.EvidenceCount
                    EvaluatedUtc = $row.EvaluatedUtc
                    Reviewer = if ($null -ne $row.Review) { $row.Review.Reviewer } else { $null }
                    OwnerConfirmationReference = if ($null -ne $row.Review) { $row.Review.OwnerConfirmationReference } else { $null }
                    ServiceEvidenceReference = if ($null -ne $row.Review) { $row.Review.ServiceEvidenceReference } else { $null }
                    DependencyEvidenceReference = if ($null -ne $row.Review) { $row.Review.DependencyEvidenceReference } else { $null }
                    AdModificationAuthorized = $false
                }
            }
        )
        $headers = @('AccountGuid','RawSpn','HostName','Port','Decision','ReasonCode','EvidenceCount',
            'EvaluatedUtc','Reviewer','OwnerConfirmationReference','ServiceEvidenceReference',
            'DependencyEvidenceReference','AdModificationAuthorized')

        $content = switch ($Format.ToUpperInvariant()) {
            'JSON' {
                [pscustomobject]@{
                    SchemaVersion = 5
                    Kind = 'SpnClassificationReport'
                    CreatedUtc = [datetime]::UtcNow.ToString('o')
                    AdvisoryOnly = $true
                    RowCounts = [pscustomobject] $summary
                    Classification = @($rows.ToArray())
                } | ConvertTo-Json -Depth 30 -WarningAction Stop
            }
            'CSV' {
                $safeRows = @(
                    foreach ($row in $flat) {
                        $safe = [ordered]@{}
                        foreach ($name in $headers) {
                            $value = $row.$name
                            # Quoting alone does not prevent spreadsheet formulas.
                            if ($value -is [string] -and
                                ($value -match '\A\s*[=+\-@＝＋－＠]' -or $value -match '\A[\t\r\n]')) {
                                $value = "'" + $value
                            }
                            $safe[$name] = $value
                        }
                        [pscustomobject] $safe
                    }
                )
                if ($safeRows.Count -eq 0) { '"' + ($headers -join '","') + '"' }
                else { ($safeRows | ConvertTo-Csv -NoTypeInformation) -join [Environment]::NewLine }
            }
            'HTML' {
                $html = [System.Text.StringBuilder]::new()
                [void] $html.AppendLine('<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>SQLManiak SPN Audit</title>')
                [void] $html.AppendLine('<meta http-equiv="Content-Security-Policy" content="default-src ''none''; style-src ''unsafe-inline''"><style>body{font-family:system-ui,sans-serif;margin:2rem;color:#17233a;background:#f5f7fb}section{background:white;padding:1rem;margin:1rem 0;border-radius:8px}table{border-collapse:collapse;font-size:.85rem}td,th{padding:.5rem;border:1px solid #d5dbea;text-align:left;overflow-wrap:anywhere}th{background:#e8eef8}.scroll{overflow:auto}h1{margin-top:0}</style></head><body>')
                [void] $html.AppendLine('<h1>SQLManiak SPN Audit</h1><p>Advisory only. Independent AD approval required. No AD modification authorized. Counts represent report rows, not unique SPNs.</p><section>')
                foreach ($name in $summary.Keys) {
                    [void] $html.AppendLine("<p>$name : $($summary[$name])</p>")
                }
                [void] $html.AppendLine('</section><div class="scroll"><table><thead><tr>')
                foreach ($name in $headers) {
                    [void] $html.Append('<th>' + [System.Net.WebUtility]::HtmlEncode($name) + '</th>')
                }
                [void] $html.AppendLine('</tr></thead><tbody>')
                foreach ($row in $flat) {
                    [void] $html.Append('<tr>')
                    foreach ($name in $headers) {
                        [void] $html.Append('<td>' + [System.Net.WebUtility]::HtmlEncode([string] $row.$name) + '</td>')
                    }
                    [void] $html.AppendLine('</tr>')
                }
                [void] $html.AppendLine('</tbody></table></div></body></html>')
                $html.ToString()
            }
        }
        if ($PSCmdlet.ShouldProcess($Path, "Create $Format advisory report")) {
            Write-SpnAuditArtifact -Path $Path -Content $content -Extension ('.' + $Format.ToLowerInvariant()) -Utf8Bom:($Format -eq 'CSV')
        }
    }
}
