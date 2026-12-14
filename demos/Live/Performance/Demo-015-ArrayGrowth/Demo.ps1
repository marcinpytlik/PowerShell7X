#Requires -Version 7.6
[CmdletBinding()]
param(
    [ValidateRange(1, 200000)][int[]]$Sizes = @(1000, 10000, 50000),
    [ValidateRange(3, 21)][int]$Trials = 5
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Get-Median {
    param([double[]]$Values)
    $Sorted = @($Values | Sort-Object)
    $Middle = [int][Math]::Floor($Sorted.Count / 2)
    if ($Sorted.Count % 2) { return $Sorted[$Middle] }
    return ($Sorted[$Middle - 1] + $Sorted[$Middle]) / 2
}

$DemoId = '015'
$Methods = @('Array +=', 'List[int]', 'Natural output')
function Invoke-Workload {
    param([string]$Method)
    switch ($Method) {
        'Array +=' {
            $Array = @()
            foreach ($N in $Items) { $Array += $N }
            $Array
        }
        'List[int]' {
            $List = [Collections.Generic.List[int]]::new()
            foreach ($N in $Items) { $List.Add($N) }
            $List
        }
        'Natural output' { foreach ($N in $Items) { $N } }
        default { throw "Unknown method: $Method" }
    }
}

function Assert-Result {
    param([object[]]$Actual)
    if ($Actual.Count -ne $Expected.Count) { throw 'Result count mismatch' }
    for ($Index = 0; $Index -lt $Expected.Count; $Index++) {
        if ($Actual[$Index] -ne $Expected[$Index]) {
            throw "Result value mismatch at index $Index"
        }
    }
}

foreach ($Size in $Sizes) {
    $Items = 1..$Size
    $Expected = $Items
    $Samples = @{}
    foreach ($Name in $Methods) { $Samples[$Name] = [Collections.Generic.List[double]]::new() }

    # One untimed warm-up per method and size; verify every result.
    foreach ($Name in $Methods) {
        $Actual = @(Invoke-Workload -Method $Name)
        Assert-Result -Actual $Actual
    }

    # Rotate execution order to reduce systematic first/last bias.
    for ($Trial = 0; $Trial -lt $Trials; $Trial++) {
        for ($Offset = 0; $Offset -lt $Methods.Count; $Offset++) {
            $Name = $Methods[($Trial + $Offset) % $Methods.Count]
            $Watch = [Diagnostics.Stopwatch]::StartNew()
            $Actual = @(Invoke-Workload -Method $Name)
            $Watch.Stop()
            Assert-Result -Actual $Actual
            $Samples[$Name].Add($Watch.Elapsed.TotalMilliseconds)
        }
    }

    foreach ($Name in $Methods) {
        $Values = $Samples[$Name].ToArray()
        $Median = Get-Median -Values $Values
        $Sorted = @($Values | Sort-Object)
        [pscustomobject]@{
            DemoId = $DemoId
            Size = $Size
            Method = $Name
            Trials = $Values.Count
            ResultCount = $Expected.Count
            MedianMs = [Math]::Round($Median, 3)
            MinMs = [Math]::Round($Sorted[0], 3)
            MaxMs = [Math]::Round($Sorted[-1], 3)
            Verified = $true
        }
    }
}
