# What install.ps1 and report.ps1 share: talking to the player, and finding the mod loader, the game and the saves.
# Needs $here, the folder of these scripts. Only looks and reads.
# Is this mod there, put there by install.bat? Its files were called completionist... until 1.2.2.
function Test-Mod($d) { (Test-Path -LiteralPath (Join-Path $d 'scripts\lib\leonidacollectibles_files.txt')) -or (Test-Path -LiteralPath (Join-Path $d 'scripts\lib\completionist_files.txt')) }
function Say($text, $colour = 'Gray') { Write-Host $text -ForegroundColor $colour }
function Stop-Here($text) { Write-Host ''; Write-Host $text -ForegroundColor Yellow; exit 1 }
function Test-Loader($d) { $d -and (Test-Path -LiteralPath (Join-Path $d 'vise_core.dll')) -and (Test-Path -LiteralPath (Join-Path $d 'scripts')) }
function Get-Parent($d) { if ($d) { Split-Path -Parent $d } }
function Select-Folder($text) {
    if ($Quiet) { return $null }
    Add-Type -AssemblyName System.Windows.Forms
    $w = New-Object System.Windows.Forms.FolderBrowserDialog
    $w.Description = $text; $w.ShowNewFolderButton = $false
    if ($w.ShowDialog() -eq 'OK') { $w.SelectedPath }
}
function Read-Json($f) { try { Get-Content -LiteralPath $f -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json } catch { } }
function Test-Runner($d) {   # the program that starts the game, not its launcher or setup
    if (-not $d -or -not (Test-Path -LiteralPath $d -PathType Container)) { return $false }
    foreach ($x in Get-ChildItem -LiteralPath $d -Filter '*.exe' -File -ErrorAction SilentlyContinue) {
        if ($x.BaseName -match '^(vodka|tequila|larp|victory|revictory|vesper|pengvin|xmem|cnf|darner|lmb|minivi|oceandrive|legend|kovak)' -and $x.BaseName -notmatch 'launcher|setup|install|updat|crash|helper|baker|native$') { return $true }
    }
    return $false
}

# What the launchers were set to: the program they start, the game folder and the folder with the saves.
$dirs = @(); $games = @(); $datas = @(); $chosen = @()   # chosen: what a launcher is set to start
$configs = foreach ($n in 'app.skuza.vodka', 'app.tequila.launcher', 'VODKA') { foreach ($r in $env:APPDATA, $env:LOCALAPPDATA) { if ($r) { Join-Path $r "$n\launcher-config.json" } } }
foreach ($f in $configs) {
    if (-not (Test-Path -LiteralPath $f)) { continue }
    $c = Read-Json $f
    foreach ($p in $c.paths, $c) {
        if (-not $p) { continue }
        if ($p.larpExe) {
            $x = Get-Parent $p.larpExe
            if ("$($c.engine)$($c.launch.engine)" -eq 'native' -and (Test-Path -LiteralPath (Join-Path $x 'native'))) { $x = Join-Path $x 'native' }   # Tequila, set to its native version
            $dirs += $x; $chosen += $x
        }
        foreach ($k in 'gameDir', 'game_dir', 'gamePath') { if ($p.$k) { $games += $p.$k } }
        if ($p.dataDir) { $datas += $p.dataDir }
    }
    $datas += Join-Path (Get-Parent $f) 'data'
}
if ($env:LOCALAPPDATA) {
    $bogdy = Join-Path $env:LOCALAPPDATA 'VIctoryBogdy\launcher'
    $picked = (Read-Json (Join-Path $bogdy 'config.json')).selected
    if ("$picked" -match '^[\w.\- ]+$' -and "$picked" -notmatch '^\.+$') { $dirs += Join-Path $bogdy "versions\$picked"; $chosen += Join-Path $bogdy "versions\$picked" }
    foreach ($n in 'victory', 'larp') { $datas += Join-Path $env:LOCALAPPDATA "$n\data" }
}
foreach ($r in $env:LOCALAPPDATA, $env:APPDATA) {
    if (-not $r) { continue }
    foreach ($t in 'release', 'dist', 'fast', 'x86_64-pc-windows-msvc\release') {
        $dirs += Get-ChildItem -Path (Join-Path $r "AmericasLauncher\sources\*\target\$t") -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.Parent; $_.FullName } | Where-Object { $_ -is [string] }
    }
}
$up = Split-Path -Parent $here   # the folder of the mod's download may lie in the mod loader
for ($i = 0; $i -lt 3 -and $up; $i++) { $dirs = @($up) + $dirs; $up = Get-Parent $up }
$dirs = @($dirs | Where-Object { $_ } | Select-Object -Unique)

# ---- all mod loaders on this PC ----
# Launchers only know the one they start. So this also looks through the folders loaders are usually unpacked to: the desktop,
# downloads, documents and the drives, a few folders deep and for 10 seconds at most. It reads the names of folders and files, nothing else.
$script:cut = $false
function Search-Loaders([string[]]$roots) {
    $skip = '^(\$.*|\..*|windows|windowsapps|programdata|appdata|users|recovery|perflogs|system volume information|node_modules|completionist_backup|leonidacollectibles_backup)$'
    $watch = [Diagnostics.Stopwatch]::StartNew(); $seen = @{}
    $todo = New-Object System.Collections.Queue
    if ($roots) { foreach ($d in $roots) { $todo.Enqueue(@($d, 4)) } }
    else {
        foreach ($n in 'Desktop', 'MyDocuments') { $todo.Enqueue(@([Environment]::GetFolderPath($n), 4)) }
        if ($env:USERPROFILE) { $todo.Enqueue(@((Join-Path $env:USERPROFILE 'Downloads'), 4)); $todo.Enqueue(@($env:USERPROFILE, 2)) }
        if ($env:LOCALAPPDATA) { $todo.Enqueue(@((Join-Path $env:LOCALAPPDATA 'Programs'), 2)) }
        foreach ($d in [IO.DriveInfo]::GetDrives()) { if ($d.DriveType -eq 'Fixed' -and $d.IsReady) { $todo.Enqueue(@($d.RootDirectory.FullName, 3)) } }
    }
    $top = @{}; foreach ($x in $todo) { if ($x[0]) { $top[$x[0].TrimEnd('\').ToLowerInvariant()] = $true } }
    while ($todo.Count) {
        if ($watch.Elapsed.TotalSeconds -gt 10) { $script:cut = $true; break }
        $d, $deep = $todo.Dequeue()
        if (-not $d) { continue }
        $key = $d.TrimEnd('\').ToLowerInvariant()
        if ($seen[$key] -ge $deep + 1) { continue }   # looked through already, at least as deep
        $seen[$key] = $deep + 1
        if ([IO.File]::Exists([IO.Path]::Combine($d, 'vise_core.dll')) -and (Test-Loader $d)) { $d; continue }   # the quick look first: there can be thousands
        try { $exe = [IO.Directory]::GetFiles($d, '*.exe').Length } catch { continue }
        if ($exe -and -not $top[$key] -and (Test-Runner $d)) { $d }   # not a program that only lies on the desktop
        if ($deep -le 0) { continue }
        try { $in = [IO.Directory]::GetDirectories($d) } catch { continue }   # not allowed, or gone
        foreach ($x in $in) { if ([IO.Path]::GetFileName($x) -notmatch $skip) { $todo.Enqueue(@($x, ($deep - 1))) } }
    }
}
# Darner usually takes VISE and its scripts from beside darner.exe, also for its native version. But there are players whose VISE
# runs in Darner\native. VISE writes its vise.log where it runs, so that decides: no log in "native" means the folder above it,
# unless VISE is only in "native".
# (Tequila is the other way round: the native version always has a folder of its own.)
function Get-Ran($d) { if (Test-Loader $d) { (Get-Item -LiteralPath (Join-Path $d 'vise.log') -ErrorAction SilentlyContinue).LastWriteTime } }   # when VISE last ran there
function Test-Inner($d) {   # d: Darner's folder. Did VISE run in its folder native last, not in d itself?
    $in = Get-Ran (Join-Path $d 'native'); $out = Get-Ran $d
    [bool](($in -and (-not $out -or $in -gt $out)) -or ((Test-Loader (Join-Path $d 'native')) -and -not (Test-Loader $d)))
}
function Get-Right($d) {
    if ($d -and (Split-Path -Leaf $d) -eq 'native') { $up = Get-Parent $d; if ((Test-Path -LiteralPath (Join-Path $up 'darner.exe')) -and -not (Get-Ran $d) -and -not (Test-Inner $up)) { return $up } }
    $d
}
function Get-Program($d) {   # the name of the program that starts the game: vodka-continued, tequila ...
    $x = Get-ChildItem -LiteralPath $d -Filter '*.exe' -File -ErrorAction SilentlyContinue | Where-Object { $_.BaseName -notmatch 'launcher|setup|install|updat|crash|helper|native$' }
    ($x | Sort-Object @{ e = { $_.BaseName -notmatch '^(vodka|tequila|larp|victory|revictory|vesper|pengvin|xmem|cnf|darner|lmb|minivi|oceandrive|legend|kovak)' } }, Name | Select-Object -First 1).BaseName
}
# When the game was last played with it, by the logs. Nothing if they don't say.
function Get-Played($d, $program, $native) {
    $f = @(Join-Path $d 'vise.log')
    if ($program -eq 'darner' -and -not $native -and $env:LOCALAPPDATA) { $f += Join-Path $env:LOCALAPPDATA 'darner\logs\darner-play-*.log' }
    if ($program -eq 'tequila' -and $native -and $env:APPDATA) { $f += Join-Path $env:APPDATA 'app.tequila.launcher\logs\tequila-native.log' }
    $x = foreach ($p in $f) { $w = Split-Path -Parent $p; if (Test-Path -LiteralPath $w) { Get-ChildItem -LiteralPath $w -Filter (Split-Path -Leaf $p) -File -ErrorAction SilentlyContinue } }
    ($x | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime
}
# One of each, with what the player may want to know: whose is it, when to pick it, is it the launcher's, does it have VISE, is this mod in it?
function Get-Loaders([string[]]$roots) {
    $had = @{}; $mine = @($chosen | ForEach-Object { "$_".TrimEnd('\').ToLowerInvariant() }); $out = @()
    $look = foreach ($d in @($dirs) + @(Search-Loaders $roots)) { if ($d) { $d = $d.TrimEnd('\'); $d; Join-Path $d 'native' } }   # a native version is a choice of its own
    foreach ($d in $look) {
        if (-not (Test-Path -LiteralPath $d -PathType Container)) { continue }
        if (-not (Test-Loader $d) -and (Test-Loader (Join-Path $d 'bin'))) { $d = Join-Path $d 'bin' }   # VISE lies beside the program
        $right = Get-Right $d
        if ($right -ne $d -and -not (Test-Mod $d)) { $d = $right }
        $vise = [bool](Test-Loader $d)
        if (Test-Path -LiteralPath (Join-Path $d 'Install-VISE.cmd')) { continue }   # VISE's own download, no mod loader
        if (-not $vise -and -not (Test-Runner $d)) { continue }
        $p = (Resolve-Path -LiteralPath $d).ProviderPath.TrimEnd('\'); $key = $p.ToLowerInvariant()
        if ($had[$key]) { continue }
        $had[$key] = $true
        $mod = $vise -and (Test-Mod $p)
        $native = (Split-Path -Leaf $p) -eq 'native'
        $home_ = if ((Split-Path -Leaf $p) -in 'native', 'bin') { Get-Parent $p } else { $p }
        $program = Get-Program $home_; if (-not $program) { $program = Get-Program $p }; if (-not $program) { $program = Split-Path -Leaf $home_ }
        $both = Test-Path -LiteralPath (Join-Path $home_ 'native')
        $inner = $program -eq 'darner' -and (Test-Inner $home_)
        $wrong = $program -eq 'darner' -and $native -ne $inner
        $when = if ($wrong -and $native) { 'Not this one: Darner uses the folder above it on this PC.' }
            elseif ($wrong) { 'Not this one: on this PC, Darner uses the folder "native" in it.' }
            elseif ($inner) { 'Pick this if you play with Darner. VISE ran here last.' }
            elseif ($program -eq 'darner') { 'Pick this if you play with Darner. It is the right one for the normal AND the native version.' }
            elseif ($program -eq 'tequila' -and $native) { 'Pick this if "Native PC renderer" is ON in Tequila (its launcher, page Play).' }
            elseif ($program -eq 'tequila' -and $both) { 'Pick this if "Native PC renderer" is OFF in Tequila (its launcher, page Play). It is off unless you turned it on.' }
            elseif ($native) { "Pick this if you play the native version of $program." }
            elseif ($both) { "Pick this if you play the normal version of $program, not the native one." }
            else { "Pick this if you start the game with $program from this folder." }
        $out += [pscustomobject]@{ Path = $p; Vise = $vise; Mod = $mod; Chosen = $mine -contains $key; At = $out.Count
            Name = $program.Substring(0, 1).ToUpperInvariant() + $program.Substring(1) + $(if ((Split-Path -Leaf $home_) -ne $program) { ", in the folder $(Split-Path -Leaf $home_)" }); Home = $home_; When = $when; Played = Get-Played $p $program $native; Wrong = $wrong }
    }
    # Those of one launcher stay together. First the launcher that was played last, and in it the one it is set to.
    $newest = @{}; foreach ($l in $out) { if ($l.Played -and (-not $newest[$l.Home] -or $l.Played -gt $newest[$l.Home])) { $newest[$l.Home] = $l.Played } }
    $out | Sort-Object @{ e = { if ($newest[$_.Home]) { -$newest[$_.Home].Ticks } else { 0 } } }, Home, Wrong, @{ e = { -not $_.Chosen } }, @{ e = { if ($_.Played) { -$_.Played.Ticks } else { 0 } } }, @{ e = { -not $_.Mod } }, At
}
