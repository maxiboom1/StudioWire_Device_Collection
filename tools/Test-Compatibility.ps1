# Executed by Test-Collection.ps1 -SelfTest using in-memory copies of the baseline.
param([Parameter(Mandatory)] $Baseline)

function New-TestVocabulary {
    $json = ConvertTo-Json -InputObject $Baseline -Depth 64 -Compress
    $copy = ConvertFrom-Json -InputObject $json -AsHashtable
    $copy.catalogVersion = '1.1.0'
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
    channels = 1
    aliases = @('Test socket')
    categories = @('video')
}
Assert-Vocabulary $extended '1.1.0'
Assert-Additive $Baseline $extended
Assert-RejectedChange 'Changed connectors.bnc.channels' { param($v) $v.connectors.bnc.channels = 2 }
Assert-RejectedChange 'Removed connectors key' { param($v) $v.connectors.Remove('bnc') }
Assert-RejectedChange 'Unknown category' { param($v) $v.connectors.bnc.categories += 'unknown' }
Assert-RejectedChange 'Removed connectors.bnc.categories' { param($v) $v.connectors.bnc.categories = @('video') }
Assert-RejectedChange 'Ambiguous connectors label' { param($v) $v.connectors.hdmi.aliases += ' bNc ' }
Assert-RejectedChange 'Removed connectors.usb-c.aliases' { param($v) $v.connectors['usb-c'].aliases = @() }
Assert-RejectedChange 'Ambiguous connectors label' { param($v) $v.connectors['db25-1'].Remove('hold') }
Assert-RejectedChange 'minor version increment' {
    param($v)
    $v.catalogVersion = '1.0.1'
    $v.connectors.hdmi.aliases += 'Extra test alias'
}
Write-Host 'Compatibility self-tests passed for one addition and eight rejected changes.'
