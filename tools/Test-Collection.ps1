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
$protocol = Join-Path $root 'protocol/1.0.0'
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

function Read-CollectionJson([string] $Path) {
    $file = Get-Item -LiteralPath $Path -Force
    if ($file.LinkType -or $file.Length -gt 4MB) { throw "Unexpected link or oversized file at $Path" }
    $raw = $utf8.GetString([IO.File]::ReadAllBytes($file.FullName))
    $document = [System.Text.Json.JsonDocument]::Parse($raw)
    try { Assert-JsonMembers $document.RootElement }
    finally { $document.Dispose() }
    return ConvertFrom-Json -InputObject $raw -AsHashtable -NoEnumerate
}

function Assert-Vocabulary($Data, [string] $Version) {
    if ($Data.catalogVersion -cne $Version) { throw "Catalog version must match directory $Version" }
    # Reuse the draft field structure for previewing same-major additions in memory.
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
            # A held physical variant may share a display name with an active term.
            # Held terms are excluded from lookup and distribution.
            if ($term.Contains('hold')) { continue }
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
            foreach ($field in 'name', 'channels', 'color', 'hold') {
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
    $changes = git -C $root diff --no-ext-diff --no-renames --diff-filter=MDT --name-only $BaseCommit -- 'vocabulary/*/catalog.json' 'protocol/*/*.schema.json'
    if ($LASTEXITCODE -ne 0) { throw 'Cannot read the requested baseline commit' }
    if ($changes) { throw "Preserve previous versioned files. Changed paths: $($changes -join ', ')" }
}

$catalogSchema = ConvertTo-Json -InputObject (Read-CollectionJson "$protocol/catalog.schema.json") -Depth 64
$collectionSchema = ConvertTo-Json -InputObject (Read-CollectionJson "$protocol/collection.schema.json") -Depth 64
$selection = '{"protocolVersion":"1.0.0","catalogVersion":"1.0.0","entryId":"schema-check","revision":1,"root":{"part":"root"}}'
if (!(Test-Json -Json $selection -Schema $collectionSchema)) { throw 'Valid selection failed the schema' }
$unexpected = $selection.Replace('"part":"root"', '"part":"root","unrecognized":true')
if (Test-Json -Json $unexpected -Schema $collectionSchema -ErrorAction SilentlyContinue) {
    throw 'Selection schema accepted an unknown property'
}

$versions = @(Get-ChildItem -LiteralPath "$root/vocabulary" -Directory -Force)
foreach ($dir in $versions) {
    if ($dir.LinkType -or $dir.Name -cnotmatch '^1\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$') {
        throw "Unsupported vocabulary directory '$($dir.Name)'"
    }
}
if ('1.0.0' -notin $versions.Name) { throw 'Missing 1.0.0 baseline' }
$previous = $null
foreach ($dir in $versions | Sort-Object { [version]$_.Name }) {
    $catalog = Read-CollectionJson (Join-Path $dir.FullName 'catalog.json')
    Assert-Vocabulary $catalog $dir.Name
    if ($previous) { Assert-Additive $previous $catalog }
    if ($dir.Name -eq '1.0.0') { $baseline = $catalog }
    $previous = $catalog
    Write-Host "$($dir.Name) passed with $($catalog.categories.Count) categories, $($catalog.frameFamilies.Count) frame families and $($catalog.connectors.Count) connector definitions including holds."
}

if ($SelfTest) {
    & "$PSScriptRoot/Test-Compatibility.ps1" -Baseline $baseline
}
Write-Host 'Draft checks passed. No release was created.'
