#Requires -Version 7.6
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$manifest = Join-Path (Split-Path $PSScriptRoot -Parent) 'SQLManiak.SPN.Audit.psd1'
$module = Import-Module $manifest -PassThru -Force
$moduleInfo = Test-ModuleManifest -Path $manifest

if ($moduleInfo.Version -ne [version]'0.7.0') { throw 'Unexpected version.' }
$expectedExports = @('ConvertFrom-SqlManiakSpn','Get-SqlManiakSpnInventory','Get-SqlManiakDelegationState','Get-SqlManiakSpnDuplicate','Resolve-SqlManiakSpnHost','Get-SqlManiakSpnComputer','Test-SqlManiakSpnEndpoint','Get-SqlManiakSpnEvidence','Get-SqlManiakSpnClassification','Export-SqlManiakSpnReport','Export-SqlManiakSpnSnapshot','Compare-SqlManiakSpnSnapshot','New-SqlManiakSpnChangeRequest')
if (@($module.ExportedFunctions.Keys).Count -ne $expectedExports.Count) { throw 'Unexpected public contract.' }
foreach ($name in $expectedExports) {
    if (-not $module.ExportedFunctions.ContainsKey($name)) { throw "Missing export: $name" }
}

$cases = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Fixtures/spn-cases.json') -Raw |
    ConvertFrom-Json
$map = @{
    ParseStatus = 'status'
    ServiceClass = 'serviceClass'
    HostName = 'hostName'
    Port = 'port'
    InstanceName = 'instanceName'
    ServiceName = 'serviceName'
    Reason = 'reason'
    RawSpn = 'spn'
}

foreach ($case in $cases) {
    $actual = ConvertFrom-SqlManiakSpn -Spn $case.spn
    if ($actual.SchemaVersion -ne 1) { throw 'Unexpected schema.' }
    foreach ($key in $map.Keys) {
        $expected = $case.($map[$key])
        $value = $actual.$key
        if (($null -eq $expected) -ne ($null -eq $value) -or
            ($null -ne $expected -and $expected -cne $value)) {
            throw "Fixture '$($case.spn)' property $key mismatch."
        }
    }
    if ($null -ne $actual.Port -and $actual.Port -isnot [int]) {
        throw 'Port must be Int32.'
    }
}

$pipelineResult = @($cases.spn | ConvertFrom-SqlManiakSpn)
if ($pipelineResult.Count -ne $cases.Count) { throw 'Pipeline lost input.' }
for ($i = 0; $i -lt $cases.Count; $i++) {
    if ($pipelineResult[$i].RawSpn -cne $cases[$i].spn) {
        throw 'Pipeline order or raw value changed.'
    }
}

Write-Output "SPN-01: PASS ($($cases.Count) fixtures, manifest, exports, pipeline)"
