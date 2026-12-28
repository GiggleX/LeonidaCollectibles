# What install.ps1 and report.ps1 share: talking to the player, and finding the mod loader, the game and the saves.
# Needs $here, the folder of these scripts. Only looks and reads.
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
        if ($x.BaseName -match '^(vodka|tequila|larp|victory|revictory|vesper|pengvin|xmem|cnf|darner|lmb|minivi|oceandrive|legend|kovak)' -and $x.BaseName -notmatch 'launcher|setup|install|updat|crash|helper|native$') { return $true }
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
        if ($p.larpExe) { $dirs += Get-Parent $p.larpExe; $chosen += Get-Parent $p.larpExe }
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
    $skip = '^(\$.*|\..*|windows|windowsapps|programdata|appdata|users|recovery|perflogs|system volume information|node_modules|completionist_backup)$'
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
# One of each, with what the player may want to know: is it the launcher's, does it have VISE, is this mod in it?
function Get-Loaders([string[]]$roots) {
    $had = @{}; $mine = @($chosen | ForEach-Object { "$_".TrimEnd('\').ToLowerInvariant() }); $out = @()
    foreach ($d in @($dirs) + @(Search-Loaders $roots)) {
        if (-not $d -or -not (Test-Path -LiteralPath $d -PathType Container)) { continue }
        foreach ($n in 'bin', 'native') { if (-not (Test-Loader $d) -and (Test-Loader (Join-Path $d $n))) { $d = Join-Path $d $n } }   # VISE lies beside the program
        $vise = [bool](Test-Loader $d)
        if (-not $vise -and -not (Test-Runner $d)) { continue }
        $p = (Resolve-Path -LiteralPath $d).ProviderPath.TrimEnd('\'); $key = $p.ToLowerInvariant()
        if ($had[$key]) { continue }
        $had[$key] = $true
        $mod = $vise -and (Test-Path -LiteralPath (Join-Path $p 'scripts\lib\completionist_files.txt'))
        $out += [pscustomobject]@{ Path = $p; Vise = $vise; Mod = $mod; Chosen = $mine -contains $key; At = $out.Count }
    }
    $out | Sort-Object @{ e = { -not $_.Chosen } }, @{ e = { -not $_.Mod } }, @{ e = { -not $_.Vise } }, At
}
