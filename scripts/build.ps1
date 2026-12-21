$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$name = 'LastCraftCost'
$source = Join-Path $root $name
$version = (Get-Content -Raw -LiteralPath (Join-Path $root 'package.json') | ConvertFrom-Json).version
if ($version -notmatch '^\d+\.\d+\.\d+$') { throw 'Invalid version' }
$toc = "$name.toc"
$manifest = Get-Content -LiteralPath (Join-Path $source $toc)
if ($manifest -cnotcontains "## Version: $version" -or $manifest -cnotcontains '## Interface: 16001') {
    throw 'Wrong version or interface in TOC'
}
$modules = @($manifest | Where-Object { $_ -match '\S' -and $_ -notmatch '^#' })
if (($modules -join ',') -cne 'Locale.lua,Quote.lua,Prices.lua,Settings.lua,Crafts.lua,Tooltips.lua,Selling.lua,Blizzard.lua,TradeSkillMaster.lua,Events.lua') {
    throw 'Unexpected module or load order'
}
if ($manifest -cnotcontains "## IconTexture: Interface\AddOns\$name\Icon") {
    throw 'Wrong addon icon in TOC'
}
$icon = [System.IO.File]::ReadAllBytes((Join-Path $source 'Icon.tga'))
if ($icon.Length -ne 18 + 128 * 128 * 4 -or $icon[2] -ne 2 -or $icon[16] -ne 32 -or
    [BitConverter]::ToUInt16($icon, 12) -ne 128 -or [BitConverter]::ToUInt16($icon, 14) -ne 128) {
    throw 'Expected an uncompressed 128x128 32-bit TGA icon'
}
$files = @($toc, 'Icon.tga') + $modules
$actual = Get-ChildItem -LiteralPath $source -Force
if (($actual | Where-Object { $_.PSIsContainer -or $_.LinkType }) -or
    (Compare-Object $files $actual.Name -CaseSensitive)) {
    throw 'Unexpected addon contents'
}

$archiveFiles = [ordered]@{}
foreach ($file in $files) {
    $archiveFiles[$file] = Join-Path $source $file
}
$archiveFiles['LICENSE'] = Join-Path $root 'LICENSE'

$dist = Join-Path $root 'dist'
[void][System.IO.Directory]::CreateDirectory($dist)
$zip = Join-Path $dist "$name-$version.zip"
$work = [System.IO.Directory]::CreateTempSubdirectory('LastCraftCost-')
$archive = Join-Path $work.FullName 'build.zip'
try {
    $writer = [System.IO.Compression.ZipFile]::Open($archive, 'Create')
    try {
        foreach ($file in $archiveFiles.Keys) {
            $entry = $writer.CreateEntry("$name/$file")
            $entry.LastWriteTime = [DateTimeOffset]'2000-01-01T00:00:00+00:00'
            $stream = $entry.Open()
            try {
                $stream.Write([System.IO.File]::ReadAllBytes($archiveFiles[$file]))
            } finally {
                $stream.Dispose()
            }
        }
    } finally {
        $writer.Dispose()
    }

    $unpacked = Join-Path $work.FullName 'unpacked'
    [System.IO.Compression.ZipFile]::ExtractToDirectory($archive, $unpacked)
    $items = Get-ChildItem -LiteralPath $unpacked -Recurse -Force
    $expected = @($name) + @($files + 'LICENSE' | ForEach-Object { Join-Path $name $_ })
    $paths = $items | ForEach-Object { [System.IO.Path]::GetRelativePath($unpacked, $_.FullName) }
    if (Compare-Object $expected $paths -CaseSensitive) { throw 'Archive contents differ' }
    foreach ($file in $archiveFiles.Keys) {
        $copy = Join-Path $unpacked $name $file
        if ((Get-FileHash -LiteralPath $copy).Hash -ne (Get-FileHash -LiteralPath $archiveFiles[$file]).Hash) {
            throw "Corrupt file: $file"
        }
        "PASS $name/$file"
    }
    Copy-Item -LiteralPath $archive -Destination $zip -Force
    Get-FileHash -LiteralPath $zip | Format-List
} finally {
    $temp = [System.IO.Path]::TrimEndingDirectorySeparator([System.IO.Path]::GetTempPath())
    if ($work.Parent.FullName -eq $temp -and $work.Name -like 'LastCraftCost-*' -and !$work.LinkType) {
        Remove-Item -LiteralPath $work.FullName -Recurse -Force
    }
}
