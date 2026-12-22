# Run in Test-Collection's scope. All mutations are confined to synthetic fixtures.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$fixtures = Join-Path $PSScriptRoot 'fixtures'
$hasGrouped = $schemas.ContainsKey('2.1.0')

function Assert-Rejected([string] $Expected, [scriptblock] $Check) {
    try { & $Check }
    catch {
        if ($_.Exception.Message.StartsWith($Expected, [StringComparison]::Ordinal)) { return }
        throw
    }
    throw "Missing rejection for '$Expected'"
}

Assert-Preset (Read-CollectionJson "$fixtures/valid-legacy.json")
foreach ($name in 'valid-4-4', 'valid-talkback') {
    $sample = Read-CollectionJson "$fixtures/$name.json"
    Assert-Layouts $sample $baseline
    if ((Assert-Interface $sample.layouts.base.io[0] $baseline) -ne 8) {
        throw "Expected eight ports on one socket in $name"
    }
    if ($hasGrouped) { Assert-Preset $sample }
    else { Assert-Rejected 'Missing or unsupported protocol 2.1.0' { Assert-Preset $sample } }
    $sample.protocolVersion = '2.0.0'
    Assert-Rejected 'Invalid Template schema' { Assert-Preset $sample }
}

# Exercise an optional card even when the checkout has only the baseline schema.
# Once the grouped protocol is present, check the complete document as well.
function Assert-InvalidCard([string] $Reason, [scriptblock] $Change, [switch] $SchemaError) {
    $sample = Read-CollectionJson "$fixtures/valid-4-4.json"
    & $Change $sample.layouts.card.io[0]
    Assert-Rejected $Reason { Assert-Layouts $sample $baseline }
    if ($hasGrouped) {
        $expected = if ($SchemaError) { 'Invalid Template schema' } else { $Reason }
        Assert-Rejected $expected { Assert-Preset $sample }
    }
}

Assert-InvalidCard 'Unknown connector assignment' { param($r) $r.subIoGroups[1].category = 'video' }
Assert-InvalidCard 'Duplicate sub-I/O' { param($r) $r.subIoGroups[1].id = 'audio' }
Assert-InvalidCard 'Invalid labels' { param($r) $r.subIoGroups[0].channelNames = @('One') }
Assert-InvalidCard 'Invalid labels' { param($r) $r.subIoGroups[0].channelNames = @('One','Two','Three',' ONE ') }
Assert-InvalidCard 'Invalid breakout width' { param($r) $r.subIoGroups[0].channels = @('output') * 22 }
Assert-InvalidCard 'Invalid grouped form' { param($r) $r.connectionMode = 'direct' } -SchemaError
Assert-InvalidCard 'Invalid grouped form' { param($r) $r.subIoGroups = @() } -SchemaError
Assert-InvalidCard 'Invalid grouped form' { param($r) $r.category = 'audio' } -SchemaError
Assert-InvalidCard 'Nested connector' { param($r) $r.subIoGroups[1].connector = 'db37' } -SchemaError

if ($hasGrouped) { Write-Host 'Flat and grouped protocol checks passed.' }
else { Write-Host 'Breakout layout checks passed. Grouped Templates require the complete 2.1.0 protocol.' }
