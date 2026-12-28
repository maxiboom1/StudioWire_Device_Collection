# Use the same pinned dialect and independent catalog binding as the real release.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
foreach ($test in 'empty','mixed','eleven','extra','legacy','nested','credentials','duplicate','blank','unsafe','newline','null') {
    $entry = Read-CollectionJson "$PSScriptRoot/fixtures/io-2/preset.json"
    $entry.protocolVersion = '2.3.0'
    $entry.documentationLinks = @(@{ name = 'User manual'; url = 'https://example.org/p.pdf?q=1#page=22' })
    $link = $entry.documentationLinks[0]
    switch ($test) {
        'empty' { $entry.documentationLinks = @() }
        'eleven' { $entry.documentationLinks = @(1..11 | ForEach-Object { @{ name = "Manual $_"; url = "https://example.org/$_" } }) }
        'extra' { $link.unknown = 1 }
        'legacy' { $entry.protocolVersion = '2.2.0' }
        'nested' { $entry.layouts.base.io[0].documentationLinks = @() }
        'credentials' { $link.url = 'https://user@example.org/' }
        'duplicate' { $entry.documentationLinks += $link }
        'blank' { $link.name = '  ' }
        'unsafe' { $link.url = 'file:///example' }
        'newline' { $link.name = "a`nb" }
        'null' { $entry.documentationLinks = $null }
    }
    try { Assert-Preset $entry }
    catch {
        if ($test -notin 'empty','mixed','eleven' -and $_.Exception.Message -match '^Invalid (Template schema|or repeated documentation link)') { continue }
        throw
    }
    if ($test -notin 'empty','mixed','eleven') { throw "Accepted invalid link test $test" }
}
Write-Host 'Documentation links passed 12 preset checks.'
