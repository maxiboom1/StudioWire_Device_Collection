# Executed by Test-Collection.ps1 -SelfTest using in-memory copies of the baseline.
param([Parameter(Mandatory)] $Baseline)

function New-TestVocabulary {
    $json = ConvertTo-Json -InputObject $Baseline -Depth 64 -Compress
    $copy = ConvertFrom-Json -InputObject $json -AsHashtable
    $copy.catalogVersion = '2.1.0'
    return $copy
}

function Assert-RejectedChange([string] $Expected, [scriptblock] $Change) {
    $copy = New-TestVocabulary
    & $Change $copy
    try {
        Assert-Vocabulary $copy $copy.catalogVersion
        Assert-Additive $Baseline $copy
    } catch {
        if ($_.Exception.Message.Contains($Expected)) { return }
        throw
    }
    throw "Missing rejection for '$Expected'"
}

$extended = New-TestVocabulary
$extended.connectors['test-connector'] = @{
    name = 'Test connector'
    contactCount = 1
    aliases = @('Test socket')
    categories = @('video')
}
Assert-Vocabulary $extended '2.1.0'
Assert-Additive $Baseline $extended
Assert-RejectedChange 'Changed connectors.bnc.contactCount' { param($v) $v.connectors.bnc.contactCount = 2 }
Assert-RejectedChange 'Removed connectors key' { param($v) $v.connectors.Remove('bnc') }
Assert-RejectedChange 'Unknown category' { param($v) $v.connectors.bnc.categories += 'unknown' }
Assert-RejectedChange 'Removed connectors.bnc.categories' { param($v) $v.connectors.bnc.categories = @('video') }
Assert-RejectedChange 'Ambiguous connectors label' { param($v) $v.connectors.hdmi.aliases += ' bNc ' }
Assert-RejectedChange 'Removed connectors.usb-c.aliases' { param($v) $v.connectors['usb-c'].aliases = @() }
Assert-RejectedChange 'Ambiguous connectors label' { param($v) $v.connectors.db9.aliases += 'DB-25' }
Assert-RejectedChange 'minor version increment' {
    param($v)
    $v.catalogVersion = '2.0.1'
    $v.connectors.hdmi.aliases += 'Extra test alias'
}
$row = @{ id='line'; category='audio'; connector='db25'; connectionMode='breakout'; channels=@('output') * 8 }
if ((Assert-Interface $row $Baseline) -ne 8) { throw "Wrong flat width" }
foreach ($width in 8,26) {
    $row.connectionMode = if ($width -eq 8) { 'direct' } else { 'breakout' }
    $row.channels = @('output') * $width
    try { Assert-Interface $row $Baseline } catch { if ($_.Exception.Message.Contains('Invalid breakout width')) { continue }; throw }
    throw 'Invalid channel width was accepted'
}
Write-Host 'Compatibility self-tests passed for one addition and eight rejected changes.'
