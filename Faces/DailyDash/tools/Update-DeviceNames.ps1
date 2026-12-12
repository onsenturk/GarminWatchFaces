<#
.SYNOPSIS
    Regenerates resources\jsonData\device_names.json (part number -> model name) for every
    product in manifest.xml, using the installed Connect IQ device profiles.
.DESCRIPTION
    Watch faces can only read the hardware part number, so the model name shown at the top
    of the face is looked up in this table. Run again after adding products to the manifest.
#>
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
$devices = Join-Path $env:APPDATA 'Garmin\ConnectIQ\Devices'

# Profiles that cover several editions, or whose names are too long or third-party brands.
$overrides = @{
    'marq2'                   = 'MARQ'
    'venud'                   = 'VENU'
    'instinctcrossoveramoled' = 'INSTINCT CROSSOVER'
    'legacyherocaptainmarvel' = 'LEGACY HERO'
    'legacyherofirstavenger'  = 'LEGACY HERO'
    'legacysagadarthvader'    = 'LEGACY SAGA'
    'legacysagarey'           = 'LEGACY SAGA'
}

[xml]$manifest = Get-Content (Join-Path $project 'manifest.xml') -Raw
$names = [ordered]@{}
foreach ($id in ($manifest.manifest.application.products.product.id | Sort-Object)) {
    $profile = Get-Content (Join-Path $devices "$id\compiler.json") -Raw -Encoding utf8 | ConvertFrom-Json
    $name = $overrides[$id]
    if (-not $name) {
        # "fēnix® 9 Pro 47mm / tactix® ..." -> "FĒNIX 9 PRO"
        $name = ($profile.displayName -split ' / ')[0]
        $name = $name -replace '[®™]', '' -replace '\s+-\s+.*$', '' -replace '\s*\(Gen 2\)', '' -replace '\s+\d+\s?mm\b', ''
        $name = ($name -replace '\s+', ' ').Trim().ToUpperInvariant()
    }
    foreach ($part in $profile.partNumbers.number) {
        if (-not $names.Contains($part)) { $names[$part] = $name }
    }
}

$out = Join-Path $project 'resources\jsonData\device_names.json'
New-Item -ItemType Directory -Force -Path (Split-Path $out) | Out-Null
[IO.File]::WriteAllText($out, ($names | ConvertTo-Json -Compress), (New-Object System.Text.UTF8Encoding $false))
"Wrote $($names.Count) part numbers for $(@($manifest.manifest.application.products.product).Count) products to $out"
