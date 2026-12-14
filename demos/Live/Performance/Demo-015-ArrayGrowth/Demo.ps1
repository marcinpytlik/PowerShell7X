#Requires -Version 7.6
<#
.SYNOPSIS
    Zmierz koszt kopiowania tablicy i porównaj z List oraz naturalnym outputem.
.NOTES
    Duration: 6 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$n=10000
$a=Measure-Command { $array=@(); foreach ($i in 1..$n) { $array += $i } }
$b=Measure-Command { $list=[Collections.Generic.List[int]]::new(); foreach ($i in 1..$n) { $list.Add($i) } }
$c=Measure-Command { $output=foreach ($i in 1..$n) { $i } }
if ($array.Count -ne $list.Count -or $list.Count -ne $output.Count) { throw 'Count mismatch' }
[pscustomobject]@{ ArrayMs=$a.TotalMilliseconds; ListMs=$b.TotalMilliseconds; OutputMs=$c.TotalMilliseconds }
