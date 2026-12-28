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
$dirs = @(); $games = @(); $datas = @()
$configs = foreach ($n in 'app.skuza.vodka', 'app.tequila.launcher', 'VODKA') { foreach ($r in $env:APPDATA, $env:LOCALAPPDATA) { if ($r) { Join-Path $r "$n\launcher-config.json" } } }
foreach ($f in $configs) {
    if (-not (Test-Path -LiteralPath $f)) { continue }
    $c = Read-Json $f
    foreach ($p in $c.paths, $c) {
        if (-not $p) { continue }
        if ($p.larpExe) { $dirs += Get-Parent $p.larpExe }
        foreach ($k in 'gameDir', 'game_dir', 'gamePath') { if ($p.$k) { $games += $p.$k } }
        if ($p.dataDir) { $datas += $p.dataDir }
    }
    $datas += Join-Path (Get-Parent $f) 'data'
}
if ($env:LOCALAPPDATA) {
    $bogdy = Join-Path $env:LOCALAPPDATA 'VIctoryBogdy\launcher'
    $picked = (Read-Json (Join-Path $bogdy 'config.json')).selected
    if ("$picked" -match '^[\w.\- ]+$' -and "$picked" -notmatch '^\.+$') { $dirs += Join-Path $bogdy "versions\$picked" }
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
