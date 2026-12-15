Set-StrictMode -Version Latest

. (Join-Path $PSScriptRoot 'Public/ConvertFrom-SqlManiakSpn.ps1')

Export-ModuleMember -Function ConvertFrom-SqlManiakSpn
