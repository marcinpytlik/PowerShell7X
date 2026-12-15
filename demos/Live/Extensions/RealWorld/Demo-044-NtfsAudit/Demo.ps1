#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Entries=@(
    [pscustomobject]@{Path='LAB/Public';SID='S-1-1-0';Type='Allow';Rights='Modify';Protected=$false}
    [pscustomobject]@{Path='LAB/Private';SID='S-1-5-32-544';Type='Allow';Rights='FullControl';Protected=$false}
    [pscustomobject]@{Path='LAB/Isolated';SID='S-1-5-32-544';Type='Allow';Rights='Read';Protected=$true}
)
$Rows=@(foreach($e in $Entries){[pscustomobject]@{Path=$e.Path;SID=$e.SID;BroadWrite=($e.SID -eq 'S-1-1-0' -and $e.Type -eq 'Allow' -and $e.Rights -in @('Modify','Write','FullControl'));InheritanceProtected=$e.Protected;Source='SIMULATED'}})
if (@($Rows|Where-Object BroadWrite).Count -ne 1 -or @($Rows|Where-Object InheritanceProtected).Count -ne 1) { throw 'ACL audit assertion failed' }
$Rows
Write-Host 'DEMO 044: PASS'
