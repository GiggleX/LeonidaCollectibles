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
        $dir = Get-Right $dir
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
# The mod's files were copied there by hand: no list of them, and none of the game's pictures. An update puts it right.
function Test-ByHand($d) { Test-Path -LiteralPath (Join-Path $d 'scripts\leonidacollectibles.luau') }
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
        Say $(if ($all.Count -eq 1) { "`nThe game can be started from one place on this PC:" } else { "`nThe game can be started from $($all.Count) places on this PC. The mod only works in the one you pick." })
        $last = $all | Where-Object { $_.Played -and -not $_.Wrong } | Sort-Object Played -Descending | Select-Object -First 1
        $group = $null
        foreach ($l in $all) {
            $n++
            if ($l.Home -ne $group) { $group = $l.Home; Say "`n  $($l.Name)" Cyan }
            Say ("  {0,2}  {1}" -f $n, $l.Path) White
            Say "      $($l.When)"
            if ($l -eq $last -and $all.Count -gt 1) { Say '      >> Probably this one: you played with it last.' Green }
            elseif ($l.Chosen -and $all.Count -gt 1) { Say '      This is what its launcher is set to.' }
            if ($l.Played) { Say "      Last played: $($l.Played.ToString('yyyy-MM-dd HH:mm'))" }
            Say "      $(if ($l.Mod) { 'This mod is in it already.' } elseif ($l.Vise) { 'Ready for this mod.' } else { 'VISE is missing here. The mod needs it, and this installer can add it.' })"
        }
        Say ''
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
    if (-not $Uninstall) { $x = Get-Right $Target.TrimEnd('\'); if ($x -ne $Target.TrimEnd('\')) { Say 'VISE never ran in this folder "native". Darner loads mods from the folder above it, so that one is used.'; $Target = $x } }
    if (-not (Test-Loader $Target)) { $Target = Add-Vise @((Resolve-Path -LiteralPath $Target).ProviderPath) | Select-Object -Last 1 }
} elseif ($Quiet) {   # nobody to ask: only what the launchers and the folders around this one say
    $all = @($dirs | Where-Object { Test-Loader $_ })
    if ($Update -or $Uninstall) { $all = @($all | Where-Object { (Test-Mod $_) -or ($Update -and (Test-ByHand $_)) }) }
    $Target = $all | Select-Object -First 1
    if (-not $Target) { $Target = Add-Vise @($dirs | Where-Object { Test-Runner $_ }) | Select-Object -Last 1 }
} else {
    Say 'Looking for mod loaders ...'
    $all = @(Get-Loaders $Look)
    if ($cut) { Say 'This took long, so not every folder was looked at.' }
    if ($Update -or $Uninstall) {   # only where the mod is; one place needs no question
        $all = @($all | Where-Object { $_.Mod -or ($Update -and $_.Vise -and (Test-ByHand $_.Path)) })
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
$list = Join-Path $to 'lib\leonidacollectibles_files.txt'   # what this script put there, for uninstalling
$listWas = Join-Path $to 'lib\completionist_files.txt'   # the same, from when the mod's files were called completionist... (until 1.2.2)
$old = @(); foreach ($l in $list, $listWas) { if (Test-Path -LiteralPath $l) { $old += @(Get-Content -LiteralPath $l -Encoding UTF8) } }
# Only names this mod uses count, whatever the list says.
$old = @($old | Where-Object { $_ -match '^((completionist|leonidacollectibles)(_map)?\.luau|lib\\(completionist|leonidacollectibles)_\w+\.(luau|png)|(completionist|leonidacollectibles)_game\\\w+\.(jpg|png))$' -and $_ -notmatch '^lib\\[a-z]+_(keys|own)\.luau$' })
# Other copies of this mod, or of CompletionistVI it is made from: VISE runs every script in "scripts" and every package, so one of
# them is a second menu on the same key. Told by what is inside, whatever the name. Only looks. What lies in packages\.disabled does not run.
function Test-Copy($f) {
    try { $text = [IO.File]::ReadAllText($f) } catch { return $false }
    $text -match 'CompletionistVI' -and $text -match 'require\(\s*["''][^"'']*(completionist|leonidacollectibles)_(data|mapview)["'']\s*\)'
}
function Find-Copies {
    foreach ($f in Get-ChildItem -LiteralPath $to -Filter '*.luau' -File -ErrorAction SilentlyContinue) {
        if ($f.Extension -eq '.luau' -and $f.Name -notin 'leonidacollectibles.luau', 'leonidacollectibles_map.luau', 'completionist.luau', 'completionist_map.luau' -and (Test-Copy $f.FullName)) { $f }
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
# Asks, then moves them into leonidacollectibles_backup. Nothing is deleted.
function Move-Copies {
    $more = @(Find-Copies)
    if (-not $more) { return }
    Say "`nThere are other copies of this mod in your mod loader. They would run next to this one, as a second menu on the same key:" Yellow
    foreach ($m in $more) { Say "  $($m.FullName)" }
    $yes = $Clean -or (-not $Quiet -and (Read-Host 'Move them into the folder leonidacollectibles_backup? Nothing is deleted. Type Y for yes, anything else leaves them') -match '^\s*(y|yes)\s*$')
    if (-not $yes) { Say 'They were left where they are. If F3 opens two menus, start this again and type Y.' Yellow; return }
    $keep = Join-Path $Target ('leonidacollectibles_backup\' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '_copies')
    foreach ($m in $more) {
        $in = Join-Path $keep $(if ($m.PSIsContainer) { 'packages' } else { 'scripts' })
        $null = New-Item -ItemType Directory -Force -Path $in
        try { Move-Item -LiteralPath $m.FullName -Destination $in; Say "  moved: $($m.Name)" } catch { Say "  $($m.Name) could not be moved: $($_.Exception.Message)" Yellow }
    }
    Say "They are in $keep"
}
# The add-on: a program of its own (mouse, a window for the menu and the map cards, the word about updates). An antivirus may take it for
# something else, because it reads the mouse. The mod works without it, so nothing here ever stops the install.
$addon = 'plugins\leonida_collectibles_addon.asi'
function Add-Addon {
    $mine = Join-Path (Split-Path -Parent $here) $addon; $at = Join-Path $Target $addon; $why = $null
    try {
        if (-not (Test-Path -LiteralPath $mine)) { $why = 'it is not in this folder any more' }
        else {
            $sum = (Get-FileHash -LiteralPath $mine -Algorithm SHA256).Hash
            $null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $at)
            Copy-Item -LiteralPath $mine -Destination $at -Force
            Start-Sleep -Milliseconds 1500   # a scanner looks at new files a moment later
            if (-not (Test-Path -LiteralPath $at)) { $why = 'it was removed right after it was copied' }
            elseif ((Get-FileHash -LiteralPath $at -Algorithm SHA256).Hash -ne $sum) { $why = 'the copy is not the same' }
        }
    } catch { $why = $_.Exception.GetBaseException().Message }
    if (-not $why) { return }
    Say "The add-on could not be installed: $why" Yellow
    if (Test-Path -LiteralPath $at) { Say 'An older version of it is still there.' Yellow }
    Say 'The mod works without it, but the mouse, the notice about updates and, on some mod loaders, the full menu and the map cards need it. The readme says more.' Yellow
}
# Until 1.2.2 the mod's files were called completionist... The player's own ones (ticks and settings, keybinds, codes of their own) are copied
# to the new names first, and checked. The old version stops only when all of the new one is there. What was the player's ends up in $keepWas,
# nothing of it is deleted. When something goes wrong, Undo-Name puts everything back.
$was = $false; $made = @(); $stopped = @(); $keepWas = Join-Path $Target ('leonidacollectibles_backup\' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '_old-names')
$mineWas = [ordered]@{ '.data\completionist.json' = '.data\leonidacollectibles.json'; 'lib\completionist_keys.luau' = 'lib\leonidacollectibles_keys.luau'; 'lib\completionist_own.luau' = 'lib\leonidacollectibles_own.luau' }
function Get-Was { @('completionist.luau', 'completionist_map.luau') + @($mineWas.Keys) | Where-Object { Test-Path -LiteralPath (Join-Path $to $_) } }
function Move-Name {
    if (-not (Get-Was)) { return }
    $script:was = $true
    foreach ($a in $mineWas.Keys) {
        $x = Join-Path $to $a; $y = Join-Path $to $mineWas[$a]
        if (-not (Test-Path -LiteralPath $x)) { continue }
        if (Test-Path -LiteralPath $y) {   # both: the one used last is right, the other one is kept
            if ((Get-Item -LiteralPath $y -Force).LastWriteTimeUtc -ge (Get-Item -LiteralPath $x -Force).LastWriteTimeUtc) { continue }
            $null = New-Item -ItemType Directory -Force -Path (Join-Path $keepWas 'new-names')
            $z = Join-Path $keepWas ('new-names\' + (Split-Path -Leaf $y)); Copy-Item -LiteralPath $y -Destination $z -Force -ErrorAction Stop
            $script:made += , @($y, $z)
        } else { $script:made += , @($y, $null) }
        Copy-Item -LiteralPath $x -Destination $y -Force -ErrorAction Stop
        if ((Get-FileHash -LiteralPath $x -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $y -Algorithm SHA256).Hash) { throw "$(Split-Path -Leaf $y) is not the same as $(Split-Path -Leaf $x)" }
    }
}
function Stop-Was {
    foreach ($f in 'completionist.luau', 'completionist_map.luau') {
        $x = Join-Path $to $f; if (-not (Test-Path -LiteralPath $x)) { continue }
        $null = New-Item -ItemType Directory -Force -Path $keepWas
        Move-Item -LiteralPath $x -Destination $keepWas -ErrorAction Stop
        $script:stopped += $f
    }
}
function Undo-Name {
    foreach ($f in 'leonidacollectibles.luau', 'leonidacollectibles_map.luau') { $x = Join-Path $to $f; if ($stopped -and $new -contains $f -and (Test-Path -LiteralPath $x)) { Remove-Item -LiteralPath $x -ErrorAction SilentlyContinue } }
    foreach ($f in $stopped) { Move-Item -LiteralPath (Join-Path $keepWas $f) -Destination $to -Force -ErrorAction SilentlyContinue }
    foreach ($m in $made) { if ($m[1]) { Copy-Item -LiteralPath $m[1] -Destination $m[0] -Force -ErrorAction SilentlyContinue } elseif (Test-Path -LiteralPath $m[0]) { Remove-Item -LiteralPath $m[0] -ErrorAction SilentlyContinue } }
}
function Clear-Was {   # the new version is complete. What can't be moved now does no harm.
    if (-not $was) { return }
    $left = @(Get-ChildItem -LiteralPath (Join-Path $to '.data') -Filter 'completionist.json*' -File -Force -ErrorAction SilentlyContinue) + @(Get-ChildItem -LiteralPath (Join-Path $to 'lib') -Filter 'completionist_*' -File)
    if (Test-Path -LiteralPath $listWas) { Remove-Item -LiteralPath $listWas -ErrorAction SilentlyContinue }
    $x = Join-Path $to 'completionist_game'; if (Test-Path -LiteralPath $x) { Remove-Empty $x }
    foreach ($f in $left) {
        if (-not (Test-Path -LiteralPath $f.FullName)) { continue }
        $in = Join-Path $keepWas (Split-Path -Leaf $f.DirectoryName); $null = New-Item -ItemType Directory -Force -Path $in
        try { Move-Item -LiteralPath $f.FullName -Destination $in -Force -ErrorAction Stop } catch { Say "  $($f.Name) could not be moved away. It is not used any more, you can delete it." Yellow }
    }
    if ((Test-Path -LiteralPath $x) -and -not (Test-Path -LiteralPath (Join-Path $keepWas 'completionist_game'))) { try { Move-Item -LiteralPath $x -Destination $keepWas -ErrorAction Stop } catch {} }
    Say "`nThe mod's files are called leonidacollectibles now. What you marked as collected, your settings and your keybinds moved along, and the old files are kept in $keepWas"
}
# The player's marks: a copy before each install. The copy of before stays, under the time its marks were saved: the five newest of these, and the oldest. A damaged file never takes the place of a good copy: the copy comes back, and the damaged one is kept.
function Test-Marks($x) { try { $t = [IO.File]::ReadAllText($x); $t.Trim().StartsWith('{') -and $null -ne (ConvertFrom-Json $t) } catch { $false } }
function Keep-Marks($data) {
    $copy = $data + '.before-install'
    if (-not (Test-Path -LiteralPath $data)) { return }
    if (Test-Marks $data) {
        if (Test-Path -LiteralPath $copy) {
            if ((Get-FileHash -LiteralPath $copy -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $data -Algorithm SHA256).Hash) { return }
            Copy-Item -LiteralPath $copy -Destination ($copy + '_' + (Get-Item -LiteralPath $copy -Force).LastWriteTime.ToString('yyyy-MM-dd_HH-mm-ss')) -Force
        }
        Copy-Item -LiteralPath $data -Destination $copy -Force
        $kept = @(Get-ChildItem -LiteralPath (Split-Path -Parent $copy) -File -Force | Where-Object { $_.Name -match ('^' + [regex]::Escape((Split-Path -Leaf $copy)) + '_\d{4}-\d\d-\d\d_\d\d-\d\d-\d\d$') } | Sort-Object Name)
        if ($kept.Count -gt 6) { $kept[1..($kept.Count - 6)] | Remove-Item -Force -ErrorAction SilentlyContinue }
        return
    }
    $aside = $data + '.damaged_' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss')
    Copy-Item -LiteralPath $data -Destination $aside -Force -ErrorAction Stop
    if ((Test-Path -LiteralPath $copy) -and (Test-Marks $copy)) {
        Copy-Item -LiteralPath $copy -Destination $data -Force -ErrorAction Stop
        Say "`nThe file with your marks was damaged. The copy from $((Get-Item -LiteralPath $copy -Force).LastWriteTime.ToString('yyyy-MM-dd HH:mm')) is in its place now. What you marked after that is missing." Yellow
    } else { Say "`nThe file with your marks is damaged, and there is no good copy of it." Yellow }
    Say "The damaged file is kept: $aside"
}
function Remove-Empty($d) { if ((Test-Path -LiteralPath $d) -and -not (Get-ChildItem -LiteralPath $d -Force)) { Remove-Item -LiteralPath $d } }

if ($Uninstall) {
    if (-not $old) { Stop-Here 'This mod was not installed there by install.bat. Nothing was changed.' }
    foreach ($f in $old) { $x = Join-Path $to $f; if (Test-Path -LiteralPath $x) { Remove-Item -LiteralPath $x } }
    foreach ($l in $list, $listWas) { if (Test-Path -LiteralPath $l) { Remove-Item -LiteralPath $l } }
    foreach ($d in 'leonidacollectibles_game', 'completionist_game') { Remove-Empty (Join-Path $to $d) }
    $x = Join-Path $Target $addon
    if (Test-Path -LiteralPath $x) { try { Remove-Item -LiteralPath $x } catch { Say "The add-on could not be deleted: $x" Yellow } }
    Get-ChildItem -Path (Join-Path (Split-Path -Parent $x) 'leonida_collectibles_addon.*.limit.txt') -File -ErrorAction SilentlyContinue | Remove-Item -ErrorAction SilentlyContinue   # its switch for more map markers. An update leaves it
    Say "`nThe mod is gone. Your collected entries and settings are still in the folder scripts\.data, in case you come back." Green
    if (Test-Path -LiteralPath (Join-Path $to 'lib\leonidacollectibles_keys.luau')) { Say 'Your keybind file is still there too: scripts\lib\leonidacollectibles_keys.luau. You can delete it.' }
    exit 0
}

# ---- the newest release ----
# Asks the releases of the mod's own page, checks what it gets, and lets the new install.ps1 do the rest.
if ($Update) {
    $page = 'https://github.com/GiggleX/LeonidaCollectibles/releases'
    $ask = 'https://api.github.com/repos/GiggleX/LeonidaCollectibles/releases/latest'
    $main = Join-Path $to 'leonidacollectibles.luau'; if (-not (Test-Path -LiteralPath $main)) { $main = Join-Path $to 'completionist.luau' }
    function Get-Version($text) { if ($text -match 'name = "Leonida Collectibles", fixed = true, icon = "book", value = "(\d+\.\d+\.\d+)"') { [version]$Matches[1] } else { [version]'1.0.0' } }   # 1.0.0 did not say
    if (-not (Test-Path -LiteralPath $main) -or (-not $old -and -not (Test-ByHand $Target))) { Stop-Here 'This mod was not installed there by install.bat. Please use install.bat once.' }
    $have = Get-Version (Get-Content -LiteralPath $main -Raw -Encoding UTF8)
    Say "Installed:   $have"
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'   # or the download takes many times as long
    try { $r = Invoke-RestMethod -Uri $ask -UserAgent 'LeonidaCollectibles-update' -TimeoutSec 30 } catch { Stop-Here "GitHub could not be asked for the newest version: $($_.Exception.Message)`nNothing was changed. You can look yourself: $page" }
    if ("$($r.tag_name)" -notmatch '^v?(\d+\.\d+\.\d+)$') { Stop-Here "The newest release has no version number this script knows.`nNothing was changed. You can look yourself: $page" }
    $newest = [version]$Matches[1]
    Say "Newest:      $newest"
    # The same version again where pictures are missing: the installer takes them out of the game. The list only has pictures it could read, so one the game does not have starts nothing.
    $gone = @($old | Where-Object { $_ -match '^leonidacollectibles_game\\' -and -not (Test-Path -LiteralPath (Join-Path $to $_)) })
    $again = $newest -eq $have -and ($gone -or -not $old)
    if ($again) { Say $(if ($old) { "`nYou have the newest version, but pictures are missing ($($gone.Count)). It is installed again to put them back." } else { "`nYou have the newest version, but it was not installed by install.bat, so the pictures from your game are missing. It is installed again with them." }) Yellow }
    if ($newest -le $have -and -not $again) { Move-Copies; Say "`nThere is nothing to do: you have the newest version." Green; exit 0 }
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
        $script = Join-Path $new 'installer\install.ps1'; $main = Join-Path $new 'scripts\leonidacollectibles.luau'
        if (-not (Test-Path -LiteralPath $script) -or -not (Test-Path -LiteralPath $main) -or (Get-Version (Get-Content -LiteralPath $main -Raw -Encoding UTF8)) -ne $newest) { Stop-Here "The download is not version $newest of this mod.`nNothing was changed." }
        Assert-Closed $Target   # the download took a while
        Say "Installing version $newest ...`n"
        $more = @('-Target', $Target); if ($Game) { $more += '-Game', $Game }; if ($Quiet) { $more += '-Quiet' }
        & powershell -NoProfile -ExecutionPolicy Bypass -File $script @more
        $done = $LASTEXITCODE
        if ($done -eq 0) {   # this folder too, so that its uninstall.bat and update.bat fit
            $own = Split-Path -Parent $here
            if ((Test-Path -LiteralPath (Join-Path $own 'install.bat')) -and (Test-Path -LiteralPath (Join-Path $own 'scripts\leonidacollectibles.luau'))) {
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
    Copy-Item -LiteralPath (Join-Path $from 'leonidacollectibles_game\row.png') -Destination $tmp

    # The descriptions of the vehicles, in the menu's languages. Without them the menu just leaves them out.
    $words = Join-Path $tmp 'texts'; $null = New-Item -ItemType Directory -Path $words
    try {
        Add-Type -Path (Join-Path $here 'texts.cs')
        $null = [GameTexts]::Save((Join-Path $Game 'data.rpf'), [string[]]@(Get-Content -LiteralPath (Join-Path $here 'texts.txt') | Where-Object { $_ }), $words)
    } catch { Say "  The descriptions of the vehicles could not be read: $($_.Exception.GetBaseException().Message)" }
    # Names that the running game can't give the mod, in all of the game's languages but English. Without them the mod shows its own.
    try {
        Add-Type -Path (Join-Path $here 'names.cs')
        $said = [GameNames]::Save($Game, [string[]]@(Get-Content -LiteralPath (Join-Path $here 'names.txt')), [string[]]@(Get-Content -LiteralPath (Join-Path $here 'texts.txt') | Where-Object { $_ }), $words)
        if ($said -match '^not read') { Say '  Some names in other languages were not found in your game, so the mod shows its own there. Your game may be another version.' }
    } catch { Say "  The names in other languages could not be read, so the mod shows its own there: $($_.Exception.GetBaseException().Message)" }
    $about = @(Get-ChildItem -LiteralPath $words -File)
    if (-not ($about.Name -like 'leonidacollectibles_about_*')) { Say '  Without the descriptions of the vehicles: they were not found in your game.' }

    # ---- the files ----
    Assert-Closed $Target   # taking the pictures out took a while
    Move-Copies
    Move-Name
    $main = Join-Path $to 'leonidacollectibles.luau'
    if ((Test-Path -LiteralPath $main) -and -not $old) {   # a CompletionistVI, or a copy made by hand
        $keep = Join-Path $Target ('leonidacollectibles_backup\' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'))
        $null = New-Item -ItemType Directory -Force -Path (Join-Path $keep 'lib')
        Copy-Item -LiteralPath $main -Destination $keep
        Get-ChildItem -LiteralPath (Join-Path $to 'lib') -Filter 'leonidacollectibles_*' | Copy-Item -Destination (Join-Path $keep 'lib')
        Say "The version that was there is kept in $keep"
    }
    $data = Join-Path $to '.data\leonidacollectibles.json'
    Keep-Marks $data
    $null = New-Item -ItemType Directory -Force -Path (Join-Path $to 'lib'), (Join-Path $to 'leonidacollectibles_game')
    $new = @()
    foreach ($f in Get-ChildItem -LiteralPath $tmp -File) { $new += 'leonidacollectibles_game\' + $f.Name; Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $to 'leonidacollectibles_game') -Force }
    foreach ($f in Get-ChildItem -LiteralPath (Join-Path $from 'lib') -Filter 'leonidacollectibles_*' -File) {   # an updated folder still has the files of before as well
        $new += 'lib\' + $f.Name; Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $to 'lib') -Force }
    foreach ($f in $about) { $new += 'lib\' + $f.Name; Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $to 'lib') -Force }
    $keys = Join-Path $to 'lib\leonidacollectibles_keys.luau'   # the player's own keybinds: never written over, and not in the list of what is taken out
    if (-not (Test-Path -LiteralPath $keys)) { Copy-Item -LiteralPath (Join-Path $here 'leonidacollectibles_keys.luau') -Destination $keys }
    Stop-Was   # or two of them would run
    foreach ($f in 'leonidacollectibles_map.luau', 'leonidacollectibles.luau') { Copy-Item -LiteralPath (Join-Path $from $f) -Destination $to -Force; $new += $f }   # last: these start the rest
    foreach ($f in $old) { $x = Join-Path $to $f; if ($new -notcontains $f -and (Test-Path -LiteralPath $x)) { Remove-Item -LiteralPath $x } }
    [IO.File]::WriteAllLines($list, [string[]]$new)
    Clear-Was
    Say "`nDone: $($rows.Count - $bad) of $($rows.Count) pictures and $($new.Count - $rows.Count + $bad) files of the mod." Green
    Say 'Your collected entries and settings are still there. Start the game; F3 opens the menu, if you did not pick another key.'
    Say "Other keys: in the menu, or before you start the game in $keys"
    Say 'While the game runs, the mod asks GitHub if there is a newer version. You can turn that off in its Settings: Help & About, Update Notice.'
    Add-Addon
} catch {
    if (-not $was) { throw }
    Undo-Name
    Stop-Here "The files could not be moved to the mod's new name: $($_.Exception.GetBaseException().Message)`nThe version you had is still there, with your collected entries and settings. Please restart your PC, close the game and your mod loader, and start this again.`nIf it still does not work, report.bat puts together what a bug report needs."
} finally {
    if ($reader) { $reader.Dispose() }
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
