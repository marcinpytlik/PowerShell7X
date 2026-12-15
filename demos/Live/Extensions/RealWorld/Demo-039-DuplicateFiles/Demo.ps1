#Requires -Version 7.6
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Root=Join-Path ([IO.Path]::GetTempPath()) ('SQLManiak-Demo-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $Root | Out-Null
try {
    foreach($f in @{ 'a.txt'='ABCD';'b.txt'='ABCD';'c.txt'='WXYZ';'d.txt'='LONGER' }.GetEnumerator()){
        [IO.File]::WriteAllText((Join-Path $Root $f.Key),$f.Value,[Text.UTF8Encoding]::new($false))
    }
    $Files=@(Get-ChildItem -LiteralPath $Root -File)
    $Candidates=@($Files | Group-Object Length | Where-Object Count -gt 1 | ForEach-Object Group)
    $Hashes=@(foreach($f in $Candidates){[pscustomobject]@{Name=$f.Name;Length=$f.Length;Hash=(Get-FileHash -LiteralPath $f.FullName).Hash}})
    $Duplicates=@($Hashes | Group-Object Hash | Where-Object Count -gt 1 | ForEach-Object {[pscustomobject]@{Files=($_.Group.Name | Sort-Object) -join ', ';Count=$_.Count;PotentialBytes=($_.Count-1)*$_.Group[0].Length}})
    if ($Candidates.Count -ne 3 -or $Duplicates.Count -ne 1 -or $Duplicates[0].PotentialBytes -ne 4) { throw 'Duplicate detection failed' }
    Write-Host '=== Duplicate groups ==='
    $Duplicates | Format-Table -AutoSize | Out-Host
    Write-Host '=== Scan summary ==='
    [pscustomobject]@{FilesScanned=$Files.Count;FilesHashed=$Candidates.Count;Deleted=0} | Format-List | Out-Host
} finally { Remove-Item -LiteralPath $Root -Recurse -Force }
Write-Host 'DEMO 039: PASS'
