# Puts the add-on of Leonida Collectibles into VISE's plugins folder, or takes it out again with -Uninstall.
# Started by install.bat and uninstall.bat. It touches one file and changes no setting of Windows or of your antivirus.
param([string]$Target, [switch]$Uninstall, [switch]$Quiet)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$name = 'leonida_collectibles_addon.asi'

function Say($text, $colour = 'Gray') { Write-Host $text -ForegroundColor $colour }
function Stop-Here($text) { Write-Host ''; Write-Host $text -ForegroundColor Yellow; exit 1 }
function Test-Loader($d) { $d -and (Test-Path -LiteralPath (Join-Path $d 'vise_core.dll')) -and (Test-Path -LiteralPath (Join-Path $d 'plugins')) }

# ---- the mod loader: next to this folder, what the VODKA launcher was set to, or asked for ----
if ($Target) {
    if (-not (Test-Loader $Target)) { Stop-Here "There is no VISE in $Target. Nothing was changed." }
} else {
    $dirs = @()
    $up = Split-Path -Parent $here
    for ($i = 0; $i -lt 3 -and $up; $i++) { $dirs += $up; $up = Split-Path -Parent $up }
    foreach ($f in @("$env:APPDATA\app.skuza.vodka\launcher-config.json", "$env:LOCALAPPDATA\app.skuza.vodka\launcher-config.json", "$env:LOCALAPPDATA\VODKA\launcher-config.json")) {
        if (Test-Path -LiteralPath $f) {
            try { $c = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json; if ($c.larpExe) { $dirs += Split-Path -Parent $c.larpExe } } catch { }
        }
    }
    $Target = $dirs | Where-Object { Test-Loader $_ } | Select-Object -First 1
    if (-not $Target -and -not $Quiet) {
        Say 'Please pick the folder of your mod loader, for example Vodka-continued.'
        Add-Type -AssemblyName System.Windows.Forms
        $w = New-Object System.Windows.Forms.FolderBrowserDialog
        $w.Description = 'The folder of your mod loader, with vise_core.dll in it (for example Vodka-continued)'
        $w.ShowNewFolderButton = $false
        if ($w.ShowDialog() -eq 'OK') { $Target = $w.SelectedPath }
    }
    if (-not (Test-Loader $Target)) { Stop-Here "No VISE found (vise_core.dll and a plugins folder).`nNothing was changed." }
}
$Target = (Resolve-Path -LiteralPath $Target).ProviderPath.TrimEnd('\', '/')
Say "Mod loader:  $Target"

foreach ($p in Get-Process) {
    $exe = $null; try { $exe = $p.Path } catch { }
    if ($exe -and $exe.StartsWith($Target + [IO.Path]::DirectorySeparatorChar, 'OrdinalIgnoreCase') -and $p.ProcessName -notlike '*launcher*') {
        Stop-Here "The game is running. Please close it, wait a few seconds and start this again.`nNothing was changed."
    }
}

$to = Join-Path (Join-Path $Target 'plugins') $name
if ($Uninstall) {
    if (-not (Test-Path -LiteralPath $to)) { Stop-Here 'The add-on is not installed there. Nothing was changed.' }
    Remove-Item -LiteralPath $to
    Say "`nThe add-on is gone. Leonida Collectibles works on without it." Green
    exit 0
}

$blocked = "`nThe add-on is not there. Your antivirus may have blocked it. You don't need it: Leonida Collectibles works" +
    "`nfully without it, only the mouse in the F3 menu and the update notice are missing."
$from = Join-Path $here $name
if (-not (Test-Path -LiteralPath $from)) { Stop-Here $blocked }
try { Copy-Item -LiteralPath $from -Destination $to -Force } catch { Stop-Here "$blocked`n($($_.Exception.Message))" }
if (-not $Quiet) { Say 'Checking that it stays there ...'; Start-Sleep -Seconds 5 }
if (-not (Test-Path -LiteralPath $to)) { Stop-Here $blocked }
Say "`nDone. In the game, press F3 and move the mouse." Green
