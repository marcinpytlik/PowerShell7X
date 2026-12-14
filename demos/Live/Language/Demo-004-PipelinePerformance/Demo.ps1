#Requires -Version 7.6
<#
.SYNOPSIS
    Porównaj trzy techniki filtrowania tych samych danych; powtórz pomiar.
.NOTES
    Duration: 7 minutes. Training draft.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$items = 1..50000
foreach ($trial in 1..3) {
    $a = Measure-Command { $x = foreach ($n in $items) { if ($n % 2 -eq 0) { $n } } }
    $b = Measure-Command { $y = $items | Where-Object { $_ % 2 -eq 0 } }
    $c = Measure-Command { $z = $items.Where({ $_ % 2 -eq 0 }) }
    if ($x.Count -ne $y.Count -or $x.Count -ne $z.Count) { throw 'Count mismatch' }
    [pscustomobject]@{ Trial=$trial; ForeachMs=$a.TotalMilliseconds; PipelineMs=$b.TotalMilliseconds; WhereMs=$c.TotalMilliseconds }
}
