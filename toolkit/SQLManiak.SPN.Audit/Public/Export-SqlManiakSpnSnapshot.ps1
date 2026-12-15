function Export-SqlManiakSpnSnapshot {
    <#
    .SYNOPSIS
    Persists observed SPN-02 inventory as a new local JSON snapshot.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [AllowEmptyCollection()][psobject[]] $Inventory,
        [Parameter(Mandatory)][string] $Path
    )
    begin { $rows = [System.Collections.Generic.List[object]]::new() }
    process {
        foreach ($row in $Inventory) {
            if ($row.SchemaVersion -ne 2) { throw 'Expected SPN-02 inventory schema 2.' }
            $rows.Add($row)
        }
    }
    end {
        $content = [pscustomobject]@{
            SchemaVersion = 5
            Kind = 'SpnInventorySnapshot'
            CreatedUtc = [datetime]::UtcNow.ToString('o')
            SnapshotId = [guid]::NewGuid().ToString()
            Inventory = @($rows.ToArray())
        } | ConvertTo-Json -Depth 30 -WarningAction Stop

        if ($PSCmdlet.ShouldProcess($Path, 'Create observed inventory snapshot')) {
            Write-SpnAuditArtifact -Path $Path -Content $content -Extension '.json'
        }
    }
}
