# Installs Leonida Collectibles, takes it out again with -Uninstall, or gets the newest release with -Update.
# Started by install.bat, uninstall.bat and update.bat. Only -Update goes online, and installing VISE where it is missing,
# which asks first. -Vise: yes to that question. -Clean: yes to moving other copies of the mod out of the way. -ViseZip: VISE's package, already downloaded.
# -Target: the mod loader, without a question. -Look: only look for mod loaders in this folder.
# It reads the pictures from the player's own copy of the game and never writes there.
param([string]$Target, [string]$Game, [switch]$Uninstall, [switch]$Update, [switch]$Quiet, [switch]$Vise, [switch]$Clean, [string]$ViseZip, [string[]]$Look)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$from = Join-Path (Split-Path -Parent $here) 'scripts'
$pack = 'data\ttdb\ui\ttdb_ui.ttpf'

. (Join-Path $here 'find.ps1')
function Test-Game($d) { $d -and (Test-Path -LiteralPath (Join-Path $d $pack)) }

# ---- the mod loader ----
# A loader without VISE: ask, then let vise.ps1 get it. Says nothing about a loader that has VISE already.
function Add-Vise($found) {
    if ($Uninstall -or $Update) {   # only another folder that has the mod helps
        $dir = if (-not $Quiet) { Select-Folder 'The folder of the mod loader this mod is installed in' }
        if ($dir -and (Test-Loader $dir)) { return $dir }
        Stop-Here 'This mod is not installed there. Nothing was changed.'
    }
    . (Join-Path $here 'vise.ps1')
    $dir = $null
    if ($found.Count -eq 1) { $dir = $found[0] }
    if (-not $dir) {
        Say 'Please pick the folder of your mod loader: the one with the program that starts the game, for example Vodka-continued.'
        $dir = Select-Folder 'The folder of your mod loader, with the program that starts the game in it (for example Vodka-continued)'
        if (-not $dir) { Stop-Here "No folder was picked. Nothing was changed.`nVISE itself is at $visePage" }
        $has = Find-Vise $dir
        if ($has) { return $has }
        if (Test-Game $dir) { Stop-Here "That is the game's own folder. VISE belongs into the folder of your mod loader.`nNothing was changed." }
        if (-not (Get-ChildItem -LiteralPath $dir -Filter '*.exe' -File) -and -not (Get-ChildItem -Path (Join-Path $dir 'bin\*.exe') -File -ErrorAction SilentlyContinue)) { Stop-Here "There is no program in $dir, so it can't be a mod loader.`nNothing was changed." }
    }
    Say "`nThis mod needs VISE (VI Script Extender, by letilav0), and it was not found in $dir" Yellow
    Say 'This script can install VISE there now. EXPERIMENTAL: there are many different mod loaders, and not all were tried.' Yellow
    Say "  - It downloads VISE's newest release (about 20 MB) from $visePage and checks it."
    Say "  - VISE's own installer puts it into the folder above. Files it replaces are kept as copies ending in .pre-vise.bak."
    Say "  - VISE's trainer menu is left out: this mod doesn't need it. Your game and your saves are not touched."
    if (-not $Vise) {
        if ($Quiet) { Stop-Here 'VISE is missing. Nothing was changed.' }
        if ((Read-Host 'Install VISE there now? Type Y for yes, anything else stops') -notmatch '^\s*(y|yes)\s*$') { Stop-Here "Nothing was changed. You can install VISE yourself: $visePage`nThen start this install.bat again." }
    }
    Assert-Closed $dir
    Install-Vise $dir $ViseZip
}
function Assert-Closed($dir) {
    foreach ($p in Get-Process) {
        $exe = $null; try { $exe = $p.Path } catch { }
        if ($exe -and $exe.StartsWith($dir.TrimEnd('\') + '\', 'OrdinalIgnoreCase') -and $p.ProcessName -notlike '*launcher*') { Stop-Here "The game is running. Please close it, wait a few seconds and start this again.`nNothing was changed." }
    }
}
# Shows every mod loader that was found, with its path, and asks. Also when there is only one.
function Select-Loader($all) {
    $n = 0
    if ($all) {
        Say $(if ($all.Count -eq 1) { "`nOne mod loader was found:" } else { "`n$($all.Count) mod loaders were found:" })
        foreach ($l in $all) {
            $n++; $about = @()
            if ($l.Chosen) { $about += 'set in your launcher' }
            if ($l.Mod) { $about += 'has this mod' }
            if (-not $l.Vise) { $about += 'without VISE' }
            Say ("  {0,2}  {1}{2}" -f $n, $l.Path, $(if ($about) { "   ($($about -join ', '))" })) White
        }
        $verb = if ($Update) { 'Which one should be updated?' } elseif ($Uninstall) { 'Which one should the mod be removed from?' } else { 'Which one do you play with?' }
        for ($try = 0; $try -lt 5; $try++) {
            $a = "$(Read-Host "$verb Type its number, F for another folder, or X to stop")".Trim()
            if ($a -match '^\d{1,3}$' -and [int]$a -ge 1 -and [int]$a -le $n) {
                $l = $all[[int]$a - 1]
                if ($l.Vise) { return $l.Path }
                return Add-Vise @($l.Path) | Select-Object -Last 1
            }
            if ($a -eq 'x') { Stop-Here 'Nothing was changed.' }
            if ($a -eq 'f') { break }
            Say "Please type a number from 1 to $n, F or X."
        }
        if ($try -eq 5) { Stop-Here 'Nothing was changed.' }
    }
    Add-Vise @() | Select-Object -Last 1   # pick a folder
}
if ($Target) {
    if (-not (Test-Path -LiteralPath $Target -PathType Container)) { Stop-Here "There is no folder $Target." }
    if (-not (Test-Loader $Target)) { $Target = Add-Vise @((Resolve-Path -LiteralPath $Target).ProviderPath) | Select-Object -Last 1 }
} elseif ($Quiet) {   # nobody to ask: only what the launchers and the folders around this one say
    $all = @($dirs | Where-Object { Test-Loader $_ })
    if ($Update -or $Uninstall) { $all = @($all | Where-Object { Test-Path -LiteralPath (Join-Path $_ 'scripts\lib\completionist_files.txt') }) }
    $Target = $all | Select-Object -First 1
    if (-not $Target) { $Target = Add-Vise @($dirs | Where-Object { Test-Runner $_ }) | Select-Object -Last 1 }
} else {
    Say 'Looking for mod loaders ...'
    $all = @(Get-Loaders $Look)
    if ($cut) { Say 'This took long, so not every folder was looked at.' }
    if ($Update -or $Uninstall) {   # only where the mod is; one place needs no question
        $all = @($all | Where-Object { $_.Mod })
        if (-not $all) { Stop-Here "This mod was not found in any mod loader. If you have not installed it with install.bat yet, do that first.`nNothing was changed." }
        if ($all.Count -eq 1) { $Target = $all[0].Path }
    }
    if (-not $Target) { $Target = Select-Loader $all }
}
$Target = (Resolve-Path -LiteralPath $Target).ProviderPath.TrimEnd('\')
Say "Mod loader:  $Target"

$log = Join-Path $Target 'vise.log'   # VISE itself has no version in its file; its log says it once the game ran
if ((Test-Path -LiteralPath $log) -and "$(Get-Content -LiteralPath $log -TotalCount 5)" -match 'vise_core bootstrap started; version=(\d+\.\d+\.\d+)') { Say "VISE:        $($Matches[1]), left as it is" }
Assert-Closed $Target

$to = Join-Path $Target 'scripts'
$list = Join-Path $to 'lib\completionist_files.txt'   # what this script put there, for uninstalling
$old = @(); if (Test-Path -LiteralPath $list) { $old = @(Get-Content -LiteralPath $list -Encoding UTF8) }
# Only names this mod uses count, whatever the list says.
$old = @($old | Where-Object { $_ -match '^(completionist(_map)?\.luau|lib\\completionist_\w+\.(luau|png)|completionist_game\\\w+\.(jpg|png))$' -and $_ -ne 'lib\completionist_keys.luau' })
# Other copies of this mod, or of CompletionistVI it is made from: VISE runs every script in "scripts" and every package, so one of
# them is a second menu on the same key. Told by what is inside, whatever the name. Only looks. What lies in packages\.disabled does not run.
function Test-Copy($f) {
    try { $text = [IO.File]::ReadAllText($f) } catch { return $false }
    $text -match 'CompletionistVI' -and $text -match 'require\(\s*["''][^"'']*completionist_(data|mapview)["'']\s*\)'
}
function Find-Copies {
    foreach ($f in Get-ChildItem -LiteralPath $to -Filter '*.luau' -File -ErrorAction SilentlyContinue) {
        if ($f.Extension -eq '.luau' -and $f.Name -notin 'completionist.luau', 'completionist_map.luau' -and (Test-Copy $f.FullName)) { $f }
    }
    $packs = Join-Path $Target 'packages'
    if (-not (Test-Path -LiteralPath $packs -PathType Container)) { return }
    foreach ($d in Get-ChildItem -LiteralPath $packs -Directory -ErrorAction SilentlyContinue) {
        if ($d.Name -eq '.disabled') { continue }
        $entry = "$((Read-Json (Join-Path $d.FullName 'vise.mod.json')).entry)"
        if (-not $entry -or $entry -match '\.\.|:') { continue }
        if (Test-Copy (Join-Path $d.FullName $entry)) { $d }
    }
}
# Asks, then moves them into completionist_backup. Nothing is deleted.
function Move-Copies {
    $more = @(Find-Copies)
    if (-not $more) { return }
    Say "`nThere are other copies of this mod in your mod loader. They would run next to this one, as a second menu on the same key:" Yellow
    foreach ($m in $more) { Say "  $($m.FullName)" }
    $yes = $Clean -or (-not $Quiet -and (Read-Host 'Move them into the folder completionist_backup? Nothing is deleted. Type Y for yes, anything else leaves them') -match '^\s*(y|yes)\s*$')
    if (-not $yes) { Say 'They were left where they are. If F3 opens two menus, start this again and type Y.' Yellow; return }
    $keep = Join-Path $Target ('completionist_backup\' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '_copies')
    foreach ($m in $more) {
        $in = Join-Path $keep $(if ($m.PSIsContainer) { 'packages' } else { 'scripts' })
        $null = New-Item -ItemType Directory -Force -Path $in
        try { Move-Item -LiteralPath $m.FullName -Destination $in; Say "  moved: $($m.Name)" } catch { Say "  $($m.Name) could not be moved: $($_.Exception.Message)" Yellow }
    }
    Say "They are in $keep"
}
function Remove-Empty($d) { if ((Test-Path -LiteralPath $d) -and -not (Get-ChildItem -LiteralPath $d -Force)) { Remove-Item -LiteralPath $d } }

if ($Uninstall) {
    if (-not $old) { Stop-Here 'This mod was not installed there by install.bat. Nothing was changed.' }
    foreach ($f in $old) { $x = Join-Path $to $f; if (Test-Path -LiteralPath $x) { Remove-Item -LiteralPath $x } }
    Remove-Item -LiteralPath $list
    Remove-Empty (Join-Path $to 'completionist_game')
    Say "`nThe mod is gone. Your ticks and settings are still in scripts\.data\completionist.json, in case you come back." Green
    if (Test-Path -LiteralPath (Join-Path $to 'lib\completionist_keys.luau')) { Say 'Your keybind file is still there too: scripts\lib\completionist_keys.luau. You can delete it.' }
    exit 0
}

# ---- the newest release ----
# Asks the releases of the mod's own page, checks what it gets, and lets the new install.ps1 do the rest.
if ($Update) {
    $page = 'https://github.com/GiggleX/LeonidaCollectibles/releases'
    $ask = 'https://api.github.com/repos/GiggleX/LeonidaCollectibles/releases/latest'
    $main = Join-Path $to 'completionist.luau'
    function Get-Version($text) { if ($text -match 'name = "Leonida Collectibles", fixed = true, icon = "book", value = "(\d+\.\d+\.\d+)"') { [version]$Matches[1] } else { [version]'1.0.0' } }   # 1.0.0 did not say
    if (-not $old -or -not (Test-Path -LiteralPath $main)) { Stop-Here 'This mod was not installed there by install.bat. Please use install.bat once.' }
    $have = Get-Version (Get-Content -LiteralPath $main -Raw -Encoding UTF8)
    Say "Installed:   $have"
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'   # or the download takes many times as long
    try { $r = Invoke-RestMethod -Uri $ask -UserAgent 'LeonidaCollectibles-update' -TimeoutSec 30 } catch { Stop-Here "GitHub could not be asked for the newest version: $($_.Exception.Message)`nNothing was changed. You can look yourself: $page" }
    if ("$($r.tag_name)" -notmatch '^v?(\d+\.\d+\.\d+)$') { Stop-Here "The newest release has no version number this script knows.`nNothing was changed. You can look yourself: $page" }
    $newest = [version]$Matches[1]
    Say "Newest:      $newest"
    if ($newest -le $have) { Move-Copies; Say "`nThere is nothing to do: you have the newest version." Green; exit 0 }
    $a = @($r.assets | Where-Object { $_.name -match '^LeonidaCollectibles(-\d+\.\d+\.\d+)?\.zip$' }) | Select-Object -First 1
    if (-not $a -or -not "$($a.browser_download_url)".StartsWith("$page/download/") -or "$($a.digest)" -notmatch '^sha256:([0-9a-f]{64})$') { Stop-Here "The release has no file this script can check.`nNothing was changed. You can get it yourself: $page" }
    $sum = $Matches[1]
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('collectibles-' + [Guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $tmp
    $done = 1
    try {
        $zip = Join-Path $tmp 'new.zip'
        Say "`nGetting $($a.name) ($([math]::Round($a.size / 1KB)) KB) ..."
        try { Invoke-WebRequest -Uri $a.browser_download_url -OutFile $zip -UserAgent 'LeonidaCollectibles-update' -TimeoutSec 300 -UseBasicParsing } catch { Stop-Here "The download did not work: $($_.Exception.Message)`nNothing was changed." }
        if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $sum) { Stop-Here "The download is not what GitHub says it should be.`nNothing was changed. Please try again later." }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $z = [IO.Compression.ZipFile]::OpenRead($zip)
        try { $odd = @($z.Entries | Where-Object { $_.FullName -notlike 'LeonidaCollectibles/*' -or $_.FullName -match '\.\.|:|\\' }) } finally { $z.Dispose() }
        if ($odd) { Stop-Here "The download does not look like this mod.`nNothing was changed." }
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, $tmp)
        $new = Join-Path $tmp 'LeonidaCollectibles'
        $script = Join-Path $new 'installer\install.ps1'; $main = Join-Path $new 'scripts\completionist.luau'
        if (-not (Test-Path -LiteralPath $script) -or -not (Test-Path -LiteralPath $main) -or (Get-Version (Get-Content -LiteralPath $main -Raw -Encoding UTF8)) -ne $newest) { Stop-Here "The download is not version $newest of this mod.`nNothing was changed." }
        Assert-Closed $Target   # the download took a while
        Say "Installing version $newest ...`n"
        $more = @('-Target', $Target); if ($Game) { $more += '-Game', $Game }; if ($Quiet) { $more += '-Quiet' }
        & powershell -NoProfile -ExecutionPolicy Bypass -File $script @more
        $done = $LASTEXITCODE
        if ($done -eq 0) {   # this folder too, so that its uninstall.bat and update.bat fit
            $own = Split-Path -Parent $here
            if ((Test-Path -LiteralPath (Join-Path $own 'install.bat')) -and (Test-Path -LiteralPath (Join-Path $own 'scripts\completionist.luau'))) {
                try { Get-ChildItem -LiteralPath $new | Copy-Item -Destination $own -Recurse -Force } catch { Say "The files in $own could not be renewed: $($_.Exception.Message)" }
            }
        }
    } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    exit $done
}

# ---- the game ----
if ($Game) {
    if (-not (Test-Game $Game)) { Stop-Here "The game's pictures are not in $Game (looked for $pack).`nNothing was changed." }
} else {
    foreach ($n in 'VISE_GAME_DIR', 'LARP_GAME_DIR', 'VICTORY_GAME_DIR') { $v = [Environment]::GetEnvironmentVariable($n); if ($v) { $games += $v } }
    foreach ($d in $Target, (Get-Parent $Target)) {
        if (-not $d) { continue }
        $f = Join-Path $d 'game-dir.txt'
        if (Test-Path -LiteralPath $f) { $games += (Get-Content -LiteralPath $f -TotalCount 1 -Encoding UTF8).Trim().Trim('"') }
        $games += $d, (Join-Path $d 'game'), (Join-Path $d 'GTA6')
    }
    $Game = $games | Where-Object { Test-Game $_ } | Select-Object -First 1
    if (-not $Game) {
        Say 'Please pick the folder GTA VI is installed in (the one with game_scarlett_master.exe).'
        $Game = Select-Folder 'The folder GTA VI is installed in, with game_scarlett_master.exe in it'
        if (-not (Test-Game $Game)) { Stop-Here "The game's pictures are not there (looked for $pack).`nNothing was changed." }
    }
}
Say "GTA VI:      $Game"

# ---- the pictures, into a folder of their own first: nothing half-done lands in the mod loader ----
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('collectibles-' + [Guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $tmp
$reader = $null
try {
    Say "`nTaking the pictures out of your game ..."
    try {
        Add-Type -Path (Join-Path $here 'pictures.cs') -ReferencedAssemblies System.Drawing
        $reader = New-Object GamePictures (Join-Path $Game $pack)
    } catch { Stop-Here "The game's picture file could not be opened: $($_.Exception.GetBaseException().Message)`nNothing was changed." }
    $rows = @(Get-Content -LiteralPath (Join-Path $here 'pictures.txt') | Where-Object { $_ }); $n = 0; $bad = 0
    foreach ($row in $rows) {
        $name, $w, $h, $key = $row.Split(' ')
        try { $reader.Save([GamePictures]::Key($key), (Join-Path $tmp "$name.jpg"), [int]$w, [int]$h, 0x171724, 88) } catch { $bad++; if ($bad -le 3) { Say "  $name is missing: $($_.Exception.GetBaseException().Message)" } }
        $n++; if ($n % 50 -eq 0) { Write-Progress -Activity 'Taking the pictures out of your game' -PercentComplete (100 * $n / $rows.Count) }
    }
    Write-Progress -Activity 'Taking the pictures out of your game' -Completed
    if ($bad -eq $rows.Count) { Stop-Here "None of the pictures could be read. Your version of the game may be a different one (this was made for 1.0.2.1).`nNothing was changed." }
    Copy-Item -LiteralPath (Join-Path $from 'completionist_game\row.png') -Destination $tmp

    # The descriptions of the vehicles, in the menu's languages. Without them the menu just leaves them out.
    $words = Join-Path $tmp 'texts'; $null = New-Item -ItemType Directory -Path $words
    try {
        Add-Type -Path (Join-Path $here 'texts.cs')
        $null = [GameTexts]::Save((Join-Path $Game 'data.rpf'), [string[]]@(Get-Content -LiteralPath (Join-Path $here 'texts.txt') | Where-Object { $_ }), $words)
    } catch { Say "  The descriptions of the vehicles could not be read: $($_.Exception.GetBaseException().Message)" }
    $about = @(Get-ChildItem -LiteralPath $words -File)
    if (-not $about) { Say '  Without the descriptions of the vehicles: they were not found in your game.' }

    # ---- the files ----
    Assert-Closed $Target   # taking the pictures out took a while
    Move-Copies
    $main = Join-Path $to 'completionist.luau'
    if ((Test-Path -LiteralPath $main) -and -not $old) {   # a CompletionistVI, or a copy made by hand
        $keep = Join-Path $Target ('completionist_backup\' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'))
        $null = New-Item -ItemType Directory -Force -Path (Join-Path $keep 'lib')
        Copy-Item -LiteralPath $main -Destination $keep
        Get-ChildItem -LiteralPath (Join-Path $to 'lib') -Filter 'completionist_*' | Copy-Item -Destination (Join-Path $keep 'lib')
        Say "The version that was there is kept in $keep"
    }
    $data = Join-Path $to '.data\completionist.json'
    if (Test-Path -LiteralPath $data) { Copy-Item -LiteralPath $data -Destination ($data + '.before-install') -Force }   # not touched, but better safe
    $null = New-Item -ItemType Directory -Force -Path (Join-Path $to 'lib'), (Join-Path $to 'completionist_game')
    $new = @()
    foreach ($f in Get-ChildItem -LiteralPath $tmp -File) { $new += 'completionist_game\' + $f.Name; Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $to 'completionist_game') -Force }
    foreach ($f in Get-ChildItem -LiteralPath (Join-Path $from 'lib') -File) { $new += 'lib\' + $f.Name; Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $to 'lib') -Force }
    foreach ($f in $about) { $new += 'lib\' + $f.Name; Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $to 'lib') -Force }
    $keys = Join-Path $to 'lib\completionist_keys.luau'   # the player's own keybinds: never written over, and not in the list of what is taken out
    if (-not (Test-Path -LiteralPath $keys)) { Copy-Item -LiteralPath (Join-Path $here 'completionist_keys.luau') -Destination $keys }
    foreach ($f in 'completionist_map.luau', 'completionist.luau') { Copy-Item -LiteralPath (Join-Path $from $f) -Destination $to -Force; $new += $f }   # last: these start the rest
    foreach ($f in $old) { $x = Join-Path $to $f; if ($new -notcontains $f -and (Test-Path -LiteralPath $x)) { Remove-Item -LiteralPath $x } }
    [IO.File]::WriteAllLines($list, [string[]]$new)
    Say "`nDone: $($rows.Count - $bad) of $($rows.Count) pictures and $($new.Count - $rows.Count + $bad) files of the mod." Green
    Say 'Your ticks and settings were left as they are. Start the game; F3 opens the menu, if you did not pick another key.'
    Say "Other keys: in the menu, or before you start the game in $keys"
    if (-not (Test-Path -LiteralPath (Join-Path $Target 'plugins\leonida_collectibles_addon.asi'))) { Say 'The optional mouse add-on is not installed: everything works without it, with keyboard and controller.' }
} finally {
    if ($reader) { $reader.Dispose() }
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
