#requires -Version 7.4
[CmdletBinding()]
param(
    [ValidatePattern('^[a-fA-F0-9]{40}$')]
    [string] $BaseCommit,
    [switch] $SelfTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$protocol = Join-Path $root 'protocol/2.0.0'
$utf8 = [Text.UTF8Encoding]::new($false, $true)

# Check raw member names before converting JSON to a dictionary.
function Assert-JsonMembers([System.Text.Json.JsonElement] $Node) {
    if ($Node.ValueKind -eq 'Object') {
        $names = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($item in $Node.EnumerateObject()) {
            if (!$names.Add($item.Name)) { throw "Duplicate JSON member '$($item.Name)'" }
            if ($item.Name -ceq '$ref' -and !$item.Value.GetString().StartsWith('#/')) {
                throw 'Only local schema references are allowed'
            }
            Assert-JsonMembers $item.Value
        }
    } elseif ($Node.ValueKind -eq 'Array') {
        foreach ($element in $Node.EnumerateArray()) { Assert-JsonMembers $element }
    }
}

function Read-CollectionJson([string] $Path, [ref] $Source) {
    $file = Get-Item -LiteralPath $Path -Force
    if ($file.LinkType -or $file.Length -gt 4MB) { throw "Unexpected link or oversized file at $Path" }
    $raw = $utf8.GetString([IO.File]::ReadAllBytes($file.FullName))
    if ($null -ne $Source) { $Source.Value = $raw }
    $document = [System.Text.Json.JsonDocument]::Parse($raw)
    try { Assert-JsonMembers $document.RootElement }
    finally { $document.Dispose() }
    return ConvertFrom-Json -InputObject $raw -AsHashtable -NoEnumerate
}

function Assert-Vocabulary($Data, [string] $Version) {
    if ($Data.catalogVersion -cne $Version) { throw "Catalog version must match directory $Version" }
    # Reuse the baseline field structure for previewing same-major additions in memory.
    $schema = ConvertFrom-Json -InputObject $catalogSchema -AsHashtable
    $schema.properties.catalogVersion.const = $Version
    $shape = ConvertTo-Json -InputObject $schema -Depth 64 -Compress
    $json = ConvertTo-Json -InputObject $Data -Depth 64 -Compress
    if (!(Test-Json -Json $json -Schema $shape)) { throw "Invalid catalog $Version" }

    foreach ($group in 'categories', 'frameFamilies', 'connectors') {
        $seen = [Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
        foreach ($key in $Data[$group].Keys) {
            $term = $Data[$group][$key]
            if ($group -eq 'connectors') {
                foreach ($category in $term.categories) {
                    if (!$Data.categories.Contains($category)) { throw "Unknown category '$category' on $key" }
                }
            }
            foreach ($name in @($term.name) + $term.aliases) {
                $label = $name.Trim()
                if (!$seen.TryAdd($label, $key)) {
                    throw "Ambiguous $group label '$label' on '$key' and '$($seen[$label])'"
                }
            }
        }
    }
}

function Assert-Additive($Before, $After) {
    $old = [version]$Before.catalogVersion
    $new = [version]$After.catalogVersion
    if ($new -le $old -or $new.Major -ne $old.Major) { throw "Expected a newer compatible version after $old" }
    foreach ($group in 'categories', 'frameFamilies', 'connectors') {
        foreach ($key in $Before[$group].Keys) {
            $prior = $Before[$group][$key]
            if (!$After[$group].Contains($key)) { throw "Removed $group key '$key'" }
            $next = $After[$group][$key]
            foreach ($field in 'name', 'contactCount', 'color') {
                if ($prior[$field] -cne $next[$field]) { throw "Changed $group.$key.$field" }
            }
            foreach ($field in 'aliases', 'categories') {
                if (!$prior.Contains($field)) { continue }
                foreach ($value in $prior[$field]) {
                    if ($value -cnotin $next[$field]) { throw "Removed $group.$key.$field value '$value'" }
                }
                if ($new.Minor -eq $old.Minor -and $prior[$field].Count -ne $next[$field].Count) {
                    throw "Additions to $group.$key.$field require a minor version increment"
                }
            }
        }
        if ($new.Minor -eq $old.Minor -and $Before[$group].Count -ne $After[$group].Count) {
            throw "New $group require a minor version increment"
        }
    }
}

if ($BaseCommit) {
    $changes = git -C $root diff --no-ext-diff --no-renames --diff-filter=MDT --name-only $BaseCommit -- 'vocabulary/*/catalog.json' 'protocol/*/*' 'devices/*/*/*'
    if ($LASTEXITCODE -ne 0) { throw 'Cannot read the requested baseline commit' }
    # Only this exact historical tree can transition to the empty baseline.
    if ($BaseCommit -ceq '6fb9512caaf9879e55aba0dbdb36eb966996cc40' -and
        !(Get-ChildItem "$root/devices" -Directory -Force)) {
        $changes = @($changes | Where-Object { $_ -cnotmatch '^(protocol/1\.0\.0/|vocabulary/1\.0\.0/|devices/blackmagic-hdmi-sdi-12g-wpsu/2/)' })
    }
    if ($changes) { throw "Preserve previous versioned files. Changed paths: $($changes -join ', ')" }
}

# A reader may be supported before the Editor publishes its files. Only complete
# protocol directories in this checkout can validate real Templates.
$pins = Read-CollectionJson "$PSScriptRoot/protocol-hashes.json"
$schemas = @{}
foreach ($dir in Get-ChildItem -LiteralPath "$root/protocol" -Force) {
    $version = $dir.Name
    if ($dir.LinkType -or !$dir.PSIsContainer -or !$pins.Contains($version)) {
        throw "Unsupported protocol path '$version'"
    }
    $expected = $pins[$version]
    $items = @(Get-ChildItem -LiteralPath $dir.FullName -Force)
    if ($items.Count -ne $expected.Count) { throw "Incomplete or extra files in protocol/$version" }
    foreach ($item in $items) {
        if ($item.LinkType -or $item.PSIsContainer -or !$expected.Contains($item.Name) -or
            (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash -ne $expected[$item.Name]) {
            throw "Unexpected protocol file or content at protocol/$version/$($item.Name)"
        }
    }
    $schema = Read-CollectionJson "$($dir.FullName)/collection.schema.json"
    $schemas[$version] = ConvertTo-Json -InputObject $schema -Depth 80 -Compress
    $selection = '{"protocolVersion":"' + $version + '","catalogVersion":"2.0.0","entryId":"schema-check","revision":1,"root":{"part":"root"}}'
    if (!(Test-Json -Json $selection -Schema $schemas[$version])) { throw "Valid selection failed for $version" }
    $unexpected = $selection.Replace('"part":"root"', '"part":"root","unrecognized":true')
    if (Test-Json -Json $unexpected -Schema $schemas[$version] -ErrorAction SilentlyContinue) {
        throw "Selection schema $version accepted an unknown property"
    }
}
if (!$schemas.ContainsKey('2.0.0')) { throw 'Missing baseline protocol 2.0.0' }
$catalogSchema = ConvertTo-Json -InputObject (Read-CollectionJson "$protocol/catalog.schema.json") -Depth 64

$versions = @(Get-ChildItem -LiteralPath "$root/vocabulary" -Directory -Force)
foreach ($dir in $versions) {
    if ($dir.LinkType -or $dir.Name -cnotmatch '^2\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$') {
        throw "Unsupported vocabulary directory '$($dir.Name)'"
    }
}
if ('2.0.0' -notin $versions.Name) { throw 'Missing 2.0.0 baseline' }
$previous = $null
$catalogs = @{}
foreach ($dir in $versions | Sort-Object { [version]$_.Name }) {
    $catalog = Read-CollectionJson (Join-Path $dir.FullName 'catalog.json')
    Assert-Vocabulary $catalog $dir.Name
    $catalogs[$dir.Name] = $catalog
    if ($previous) { Assert-Additive $previous $catalog }
    if ($dir.Name -eq '2.0.0') { $baseline = $catalog }
    $previous = $catalog
    Write-Host "$($dir.Name) passed with $($catalog.categories.Count) categories, $($catalog.frameFamilies.Count) frame families and $($catalog.connectors.Count) connector definitions."
}

function Assert-Interface($Row, $Catalog) {
    $connector = $Catalog.connectors[$Row.connector]
    $grouped = $Row.Contains('subIoGroups')
    $parts = @($Row)
    if ($grouped) { $parts = $Row.subIoGroups }
    if ($grouped -and ($Row.connectionMode -cne 'breakout' -or $Row.Contains('category') -or
        $Row.Contains('channels') -or $Row.Contains('channelNames') -or !$parts.Count)) {
        throw "Invalid grouped form on $($Row.id)"
    }
    $width = 0
    $ids = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($part in $parts) {
        if ($grouped -and ($part.Contains('connector') -or $part.Contains('subIoGroups'))) {
            throw "Nested connector or sub-I/O on $($Row.id)"
        }
        if (!$ids.Add($part.id)) { throw "Duplicate sub-I/O on $($Row.id)" }
        if (!$connector -or $connector.Contains('hold') -or !$Catalog.categories.Contains($part.category) -or
            $Catalog.categories[$part.category].Contains('hold') -or $part.category -cnotin $connector.categories) {
            throw "Unknown connector assignment on $($Row.id) / $($part.id)"
        }
        $width += $part.channels.Count
        if ($part.Contains('channelNames')) {
            $labels = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
            foreach ($name in $part.channelNames) {
                if ([string]::IsNullOrWhiteSpace($name) -or $name.Length -gt 512 -or !$labels.Add($name.Trim())) {
                    throw "Invalid labels on $($Row.id) / $($part.id)"
                }
            }
            if ($labels.Count -ne $part.channels.Count) {
                throw "Invalid labels on $($Row.id) / $($part.id)"
            }
        }
    }
    if ($width -lt 1 -or $width -gt 256 -or ($Row.connectionMode -ceq 'direct' -and ($grouped -or $width -ne 1)) -or
        ($connector['contactCount'] -and $width -gt $connector.contactCount)) { throw "Invalid breakout width on $($Row.id)" }
    return $width
}

function Assert-Layouts($Data, $Catalog) {
    foreach ($layout in $Data.layouts.Values) {
        $total = 0L
        $ids = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($row in $layout.io) {
            if (!$ids.Add($row.id)) { throw "Duplicate interface $($row.id)" }
            $width = Assert-Interface $row $catalog
            $total += $row.quantity * $width
            if ($total -gt 65536) { throw "Too many ports at $($row.id)" }
        }
    }
}

function Assert-Preset($Data, [string] $Json) {
    if (!$schemas.ContainsKey($Data.protocolVersion)) {
        throw "Missing or unsupported protocol $($Data.protocolVersion) for $($Data.entryId)"
    }
    $catalog = $catalogs[$Data.catalogVersion]
    if (!$catalog -or !$catalog.categories.Contains($Data.category) -or $catalog.categories[$Data.category].Contains('hold')) {
        throw "Unknown vocabulary or category for $($Data.entryId)"
    }
    # Bind the declared inventory independently of the reader version. Never
    # substitute the newest vocabulary for a missing historical assignment.
    $schema = ConvertFrom-Json -InputObject $schemas[$Data.protocolVersion] -AsHashtable
    $schema.'$defs'.preset.properties.catalogVersion = @{ const = $Data.catalogVersion }
    $shape = ConvertTo-Json -InputObject $schema -Depth 80 -Compress
    if (!$Json) { $Json = ConvertTo-Json -InputObject $Data -Depth 80 -Compress }
    if (!(Test-Json -Json $Json -Schema $shape -ErrorAction SilentlyContinue)) {
        throw "Invalid Template schema for $($Data.entryId) on protocol $($Data.protocolVersion)"
    }
    if ($Data.Contains('documentationLinks')) {
        $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($link in $Data.documentationLinks) {
            $address = $null
            if ([string]::IsNullOrWhiteSpace($link.name) -or $link.name -match '[\p{Cc}\p{Zl}\p{Zp}]' -or
                $link.url -cnotmatch '^https://' -or $link.url -match '[\s\\\p{Cc}]|^https://[^/?#]*@|%(?![\da-f]{2})' -or
                ![Uri]::TryCreate($link.url,[UriKind]::Absolute,[ref]$address) -or !$address.Host -or $address.UserInfo -or
                !$seen.Add($link.url)) {
                throw "Invalid or repeated documentation link in $($Data.entryId)"
            }
        }
    }
    Assert-Layouts $Data $catalog
}

$files = @(Get-ChildItem "$root/devices" -Force -File -Recurse)
$allowed = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
[void]$allowed.Add([IO.Path]::GetFullPath("$root/devices/README.md"))
foreach ($file in $files | Where-Object Name -CEQ 'preset.json') {
    $source = $null
    $data = Read-CollectionJson $file.FullName ([ref]$source)
    Assert-Preset $data $source
    $dir = [IO.Path]::GetFullPath("$root/devices/$($data.entryId)/$($data.revision)")
    if ($dir -cne $file.DirectoryName) { throw "Wrong Template path for $file" }
    [void]$allowed.Add($file.FullName)
    if ($data.Contains('assets')) {
        foreach ($asset in $data.assets.Values) {
            $path = [IO.Path]::GetFullPath("$dir/assets/$($asset.file)")
            if (!$allowed.Add($path) -or (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $asset.sha256) {
                throw "Duplicate or changed asset $path"
            }
        }
    }
}
foreach ($file in $files) {
    if ($file.LinkType -or !$allowed.Contains($file.FullName)) { throw "Unexpected device file $file" }
}

if ($SelfTest) {
    & "$PSScriptRoot/Test-Compatibility.ps1" -Baseline $baseline
    & "$PSScriptRoot/Test-SubIo.ps1"
    if ($schemas.ContainsKey('2.3.0')) { & "$PSScriptRoot/Test-Links.ps1" }
    if ($schemas.ContainsKey('2.2.0')) { & "$PSScriptRoot/Test-Visibility.ps1" }
}
Write-Host 'Collection checks passed. No release was created.'
