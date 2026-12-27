# Installs Leonida Collectibles, or takes it out again with -Uninstall. Started by install.bat and uninstall.bat.
# It reads the pictures from the player's own copy of the game and never writes there.
param([string]$Target, [string]$Game, [switch]$Uninstall, [switch]$Quiet)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$from = Join-Path (Split-Path -Parent $here) 'scripts'
$pack = 'data\ttdb\ui\ttdb_ui.ttpf'

function Say($text, $colour = 'Gray') { Write-Host $text -ForegroundColor $colour }
function Stop-Here($text) { Write-Host ''; Write-Host $text -ForegroundColor Yellow; exit 1 }
function Test-Loader($d) { $d -and (Test-Path -LiteralPath (Join-Path $d 'vise_core.dll')) -and (Test-Path -LiteralPath (Join-Path $d 'scripts')) }
function Test-Game($d) { $d -and (Test-Path -LiteralPath (Join-Path $d $pack)) }
function Get-Parent($d) { if ($d) { Split-Path -Parent $d } }
function Select-Folder($text) {
    if ($Quiet) { return $null }
    Add-Type -AssemblyName System.Windows.Forms
    $w = New-Object System.Windows.Forms.FolderBrowserDialog
    $w.Description = $text; $w.ShowNewFolderButton = $false
    if ($w.ShowDialog() -eq 'OK') { $w.SelectedPath }
}

# What the VODKA launcher was set to: the game folder and the program it starts.
$dirs = @(); $games = @()
foreach ($f in @("$env:APPDATA\app.skuza.vodka\launcher-config.json", "$env:LOCALAPPDATA\app.skuza.vodka\launcher-config.json", "$env:LOCALAPPDATA\VODKA\launcher-config.json")) {
    if (Test-Path -LiteralPath $f) {
        try {
            $c = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($c.larpExe) { $dirs += Get-Parent $c.larpExe }
            foreach ($k in 'gameDir', 'game_dir', 'gamePath') { if ($c.$k) { $games += $c.$k } }
        } catch { }
    }
}

# ---- the mod loader ----
if ($Target) {
    if (-not (Test-Loader $Target)) { Stop-Here "There is no VISE in $Target. Please install VISE first, then try again." }
} else {
    $up = Split-Path -Parent $here
    for ($i = 0; $i -lt 3 -and $up; $i++) { $dirs = @($up) + $dirs; $up = Get-Parent $up }
    $Target = $dirs | Where-Object { Test-Loader $_ } | Select-Object -First 1
    if (-not $Target) {
        Say 'Please pick the folder of your mod loader, for example Vodka-continued.'
        $Target = Select-Folder 'The folder of your mod loader, with vise_core.dll in it (for example Vodka-continued)'
        if (-not (Test-Loader $Target)) { Stop-Here "No VISE found there (vise_core.dll and a scripts folder). Install VISE first: this mod needs it.`nNothing was changed." }
    }
}
$Target = (Resolve-Path -LiteralPath $Target).ProviderPath.TrimEnd('\')
Say "Mod loader:  $Target"

function Assert-Closed {
    foreach ($p in Get-Process) {
        $exe = $null; try { $exe = $p.Path } catch { }
        if ($exe -and $exe.StartsWith($Target + '\', 'OrdinalIgnoreCase') -and $p.ProcessName -notlike '*launcher*') { Stop-Here "The game is running. Please close it, wait a few seconds and start this again.`nNothing was changed." }
    }
}
Assert-Closed

$to = Join-Path $Target 'scripts'
$list = Join-Path $to 'lib\completionist_files.txt'   # what this script put there, for uninstalling
$old = @(); if (Test-Path -LiteralPath $list) { $old = @(Get-Content -LiteralPath $list -Encoding UTF8) }
# Only names this mod uses count, whatever the list says.
$old = @($old | Where-Object { $_ -match '^(completionist\.luau|lib\\completionist_\w+\.(luau|png)|completionist_game\\\w+\.(jpg|png))$' })
function Remove-Empty($d) { if ((Test-Path -LiteralPath $d) -and -not (Get-ChildItem -LiteralPath $d -Force)) { Remove-Item -LiteralPath $d } }

if ($Uninstall) {
    if (-not $old) { Stop-Here 'This mod was not installed there by install.bat. Nothing was changed.' }
    foreach ($f in $old) { $x = Join-Path $to $f; if (Test-Path -LiteralPath $x) { Remove-Item -LiteralPath $x } }
    Remove-Item -LiteralPath $list
    Remove-Empty (Join-Path $to 'completionist_game')
    Say "`nThe mod is gone. Your ticks and settings are still in scripts\.data\completionist.json, in case you come back." Green
    exit 0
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

    # ---- the files ----
    Assert-Closed   # taking the pictures out took a while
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
    Copy-Item -LiteralPath (Join-Path $from 'completionist.luau') -Destination $to -Force   # last: it is the one that starts the rest
    $new += 'completionist.luau'
    foreach ($f in $old) { $x = Join-Path $to $f; if ($new -notcontains $f -and (Test-Path -LiteralPath $x)) { Remove-Item -LiteralPath $x } }
    [IO.File]::WriteAllLines($list, [string[]]$new)
    Say "`nDone: $($rows.Count - $bad) of $($rows.Count) pictures and $($new.Count - $rows.Count + $bad) files of the mod." Green
    Say 'Your ticks and settings were left as they are. Start the game; F3 opens the menu.'
} finally {
    if ($reader) { $reader.Dispose() }
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
