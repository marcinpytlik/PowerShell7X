#Requires -Version 7.0
function Resolve-InventoryPath {
    param([Parameter(Mandatory)][string]$Path)
    $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
}
Export-ModuleMember -Function Resolve-InventoryPath
