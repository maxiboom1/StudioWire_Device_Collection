# Invoke in Test-Collection's scope. The normal validator supplies the pinned schema and terms.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$fixtures = "$PSScriptRoot/fixtures/io-2"
$cases = Read-CollectionJson "$fixtures/cases.json"
foreach ($case in $cases) {
    $preset = Read-CollectionJson "$fixtures/preset.json"
    $row = $preset.layouts.card.io[0]
    switch ($case.target) {
        'optional' {
            if ($case.Contains('omit')) { $row.Remove('hiddenByDefault') }
            else { $row.hiddenByDefault = $case.value }
        }
        'subIo' { $preset.layouts.base.io[0].subIoGroups[0].hiddenByDefault = $case.value }
        'channel' { $row.channels[0] = @{ hiddenByDefault = $case.value } }
        'layout' { $preset.layouts.card.hiddenByDefault = $case.value }
        'legacy' { $preset.protocolVersion = '2.1.0' }
        default { throw "Unknown example $($case.target)" }
    }
    try { Assert-Preset $preset }
    catch {
        if (!$case.valid -and $_.Exception.Message.StartsWith('Invalid Template schema')) { continue }
        throw
    }
    if (!$case.valid) { throw "Accepted an invalid default on $($case.target)" }
}

$selection = @{
    protocolVersion = '2.2.0'
    catalogVersion = '2.0.0'
    entryId = 'visibility-example'
    revision = 1
    root = @{ custom = @{ kind='device'; manufacturer='Example'; model='Custom'; rackSizeRu=1; positions=@(); io=@($row) } }
}
$row.Remove('hiddenByDefault')
function Test-Selection {
    $raw = ConvertTo-Json -InputObject $selection -Depth 80 -Compress
    Test-Json -Json $raw -Schema $schemas['2.2.0'] -ErrorAction SilentlyContinue
}
if (!(Test-Selection)) { throw 'Valid Custom selection failed' }
$row.hiddenByDefault = $false
if (Test-Selection) { throw 'Accepted hiddenByDefault in Custom hardware' }
Write-Host "I/O visibility passed $($cases.Count) preset examples and 2 Custom selections."
