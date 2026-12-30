# Puts what a bug report needs into one zip. Started by report.bat. It only reads your files and copies them, and sends nothing.
# -Skip 1,3: leave these out (only with -Quiet; without it, you are asked what goes in). -Out: where the zip goes. -Quiet: no questions, and no windows at the end.
param([string]$Target, [string]$Out, [string]$Skip, [switch]$Quiet)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$page = 'https://github.com/GiggleX/LeonidaCollectibles/issues/new/choose'
. (Join-Path $here 'find.ps1')

if (-not $Target) {
    $all = @(Get-Loaders | Where-Object { $_.Mod })
    $Target = $all | Select-Object -First 1 | ForEach-Object { $_.Path }
    if ($all.Count -gt 1 -and -not $Quiet) {
        Say 'This mod is installed in several mod loaders:'
        for ($i = 0; $i -lt $all.Count; $i++) { Say "  $($i + 1)  $($all[$i].Path)" White }
        $n = Read-Host 'Which one is the report about? Its number, or Enter for the first'
        if ($n -match '^\d{1,2}$' -and [int]$n -ge 1 -and [int]$n -le $all.Count) { $Target = $all[[int]$n - 1].Path }
    }
}
if (-not $Target) {
    Say 'Please pick the folder of your mod loader, for example Vodka-continued.'
    $Target = Select-Folder 'The folder of your mod loader, with vise_core.dll in it (for example Vodka-continued)'
}
if (-not (Test-Loader $Target)) { Stop-Here "No mod loader with VISE was found. No zip was made." }
$Target = (Resolve-Path -LiteralPath $Target).ProviderPath.TrimEnd('\')

# The newest save of the story. SARC0000 to SARC0014 are saves by hand, SARC0015 is the autosave.
$datas += (Join-Path $Target 'data'), (Join-Path $Target 'Larp\data')
$save = $null
foreach ($d in $datas | Where-Object { $_ } | Select-Object -Unique) {
    foreach ($s in Get-ChildItem -Path (Join-Path ([Management.Automation.WildcardPattern]::Escape($d)) '7952987A\saves\*\*\SARC00*\v*') -Directory -ErrorAction SilentlyContinue) {
        $f = Get-Item -LiteralPath (Join-Path $s.FullName '0') -ErrorAction SilentlyContinue
        if ($f -and (-not $save -or $f.LastWriteTime -gt $save.LastWriteTime)) { $save = $f }
    }
}

function Read-Shared($f) {   # also while the game has it open
    $s = New-Object IO.FileStream($f, 'Open', 'Read', 'ReadWrite, Delete')
    try { $m = New-Object IO.MemoryStream; $s.CopyTo($m); , $m.ToArray() } finally { $s.Dispose() }
}
function Remove-Names($text) {   # your Windows name and the name of your PC
    $text = [regex]::Replace($text, '(?i)([\\/]+Users[\\/]+)[^\\/:*?"<>|\r\n]+', '${1}(name removed)')
    foreach ($n in $env:USERNAME, $env:COMPUTERNAME) { if ("$n".Length -ge 3) { $text = [regex]::Replace($text, '(?i)(?<![a-z0-9])' + [regex]::Escape($n) + '(?![a-z0-9])', '(name removed)') } }
    $text
}

$log = Join-Path $Target 'vise.log'; $own = Join-Path $Target 'scripts\.data\leonidacollectibles.json'; $keys = Join-Path $Target 'scripts\lib\leonidacollectibles_keys.luau'
if (-not (Test-Path -LiteralPath $own)) { $own = Join-Path $Target 'scripts\.data\completionist.json' }   # until 1.2.2
if (-not (Test-Path -LiteralPath $keys)) { $keys = Join-Path $Target 'scripts\lib\completionist_keys.luau' }
$all = @()
if ($save) {
    $slot = $save.Directory.Parent.Name.Substring(0, 8)
    $what = if ($slot -eq 'SARC0015') { 'your autosave' } else { "save $([int]$slot.Substring(4) + 1), made by hand" }
    $all += @{ Name = "$slot-save.bin"; What = "a copy of your savegame ($(if ($slot -eq 'SARC0015') { 'autosave' } else { 'saved by hand' }))"; From = $save.FullName; Title = "Your newest save ($what, from $($save.LastWriteTime.ToString('yyyy-MM-dd HH:mm')))"
        About = @('A copy of the whole save file: how far you are in the story, what you collected, bought and wear, your money', 'and your statistics. Whoever has it can probably play on from it. It is the game''s own format, so it can''t be read',
            'like a text. In the saves we looked through there was no player name, e-mail address or account name, but we', 'don''t know what every value in it means. The folder it comes from is not named in the zip.') }
}
if (Test-Path -LiteralPath $log) {
    $all += @{ Name = 'vise.log'; What = 'the log of VISE and your mods'; From = $log; Names = $true; Title = 'vise.log, what VISE and your mods wrote down since the game last started'
        About = @('The names of all your mods and scripts, the folders they are in, versions, times and errors, and what this mod', 'checked. Your Windows name and the name of your PC are replaced by "(name removed)"; other folder names stay.', 'Other mods write into this file too, and what they write is not ours: look into it if you are not sure.') }
}
if (Test-Path -LiteralPath $own) {
    $all += @{ Name = 'leonidacollectibles.json'; What = 'what you marked, and the mod''s settings'; From = $own; Names = $true; Title = 'leonidacollectibles.json, the mod''s own file'
        About = @('What you marked as collected or done for each save, the mod''s settings, where in the game world some things were found,', 'which clothes you own, and when and how long you played your last sessions (date and time).') }
}
if (Test-Path -LiteralPath $keys) {
    $all += @{ Name = 'leonidacollectibles_keys.luau'; What = 'your keybind file'; From = $keys; Names = $true; Title = 'leonidacollectibles_keys.luau, your keybind file'
        About = @('The keys and buttons you set in that file, and anything else you typed into it.') }
}
if (-not $all) { Stop-Here "Nothing was found to report: no save, no vise.log and no file of the mod.`nNo zip was made." }

Say "`nThis makes ONE ZIP for a bug report. Please read this first." White
Say "`nWhat can go into it:" White
for ($i = 0; $i -lt $all.Count; $i++) {
    $f = $all[$i]
    Say "`n  $($i + 1)  $($f.Title)" Cyan
    foreach ($l in $f.About) { Say "     $l" }
}
if (-not $save) { Say "`n  (Your save was not found, so it is not in the list.)" Yellow }
Say "`nWhat becomes public:" White
Say '  - Now: nothing. The zip stays on your PC, and this script sends nothing.'
Say '  - If you add the zip to a report on GitHub: everything in it. Reports there are public. Anyone can see yours,'
Say '    with your GitHub name on it, download the zip and open every file in it.'
Say '  - GitHub takes the file the moment you drop it into the page, even before you press the button that posts the report.'
Say '    So decide before that.'
Say '  - You can delete a file or a report later, but others may have a copy by then, and an old link may still work.'
Say '  - You choose which files go in. If you don''t want to share the zip, the form also takes a screenshot.'

function Read-Numbers($text) {   # "2", "2,3" or "2 3". Nothing, when one of them is no number of the list
    $list = @()
    foreach ($n in $text -split '[,;\s]+' | Where-Object { $_ }) {
        if ($n -notmatch '^\d{1,2}$' -or [int]$n -lt 1 -or [int]$n -gt $all.Count) { $script:wrong = $n; return }
        $list += [int]$n
    }
    , $list
}
function Say-Files($files) { foreach ($f in $files) { Say "  $($f.Name): $($f.What)" } }

$no = '^\s*(n|no)\s*$'
if ($Quiet) {
    $left = Read-Numbers "$Skip"
    if ($null -eq $left) { Stop-Here "`"$wrong`" is none of the numbers above. No zip was made, please start this again." }
    $in = @(for ($i = 0; $i -lt $all.Count; $i++) { if ($left -notcontains ($i + 1)) { $all[$i] } })
    if (-not $in) { Stop-Here 'Everything was left out. No zip was made.' }
} else {
    while ($true) {
        Say "`nType the numbers of the files you want in the zip, for example 2 or 2,3. Enter: all of them. N: no zip." White
        $answer = "$(Read-Host 'Your choice')"
        if ($answer -match $no) { Stop-Here 'No zip was made.' }
        $want = Read-Numbers $answer
        if ($null -eq $want) { Say "`"$wrong`" is none of the numbers above." Yellow; continue }
        if (-not $want) { $want = 1..$all.Count }
        $in = @(); $rest = @()
        for ($i = 0; $i -lt $all.Count; $i++) { if ($want -contains ($i + 1)) { $in += $all[$i] } else { $rest += $all[$i] } }
        Say "`nThis goes into the zip:" White
        Say-Files $in
        if ($rest) { Say 'This stays out:' White; Say-Files $rest }
        $answer = "$(Read-Host 'Make the zip? Enter or Y: yes. C: choose again. N: no zip')"
        if ($answer -match $no) { Stop-Here 'No zip was made.' }
        if ($answer -match '^\s*(y|yes)?\s*$') { break }
    }
}

if (-not $Out) {
    $Out = Split-Path -Parent $here
    try { $t = Join-Path $Out ([Guid]::NewGuid().ToString('N')); [IO.File]::WriteAllText($t, ''); [IO.File]::Delete($t) } catch { $Out = [Environment]::GetFolderPath('Desktop') }
}
$zip = Join-Path $Out ('bug-report-' + (Get-Date -Format 'yyyy-MM-dd-HHmmss') + '.zip')
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$done = $false
$z = [IO.Compression.ZipFile]::Open($zip, 'Create')
try {
    foreach ($f in $in) {
        $bytes = Read-Shared $f.From
        if ($f.Names) { $bytes = [Text.Encoding]::UTF8.GetBytes((Remove-Names ([Text.Encoding]::UTF8.GetString($bytes)))) }
        $e = $z.CreateEntry($f.Name).Open()
        try { $e.Write($bytes, 0, $bytes.Length) } finally { $e.Dispose() }
    }
    $done = $true
} finally { $z.Dispose(); if (-not $done) { Remove-Item -LiteralPath $zip } }

Say "`nDone. Nothing was sent. The zip is here:" Green
Say "  $zip"
Say 'In it:'
$z = [IO.Compression.ZipFile]::OpenRead($zip)
try { foreach ($e in $z.Entries) { Say ("  {0}: {1} ({2:N0} KB)" -f $e.FullName, ($in | Where-Object { $_.Name -eq $e.FullName }).What, [math]::Ceiling($e.Length / 1KB)) } } finally { $z.Dispose() }
Say 'It is a normal zip: open it and look, if you like.'
if (-not $Quiet) {
    Say "`nTo report: fill in the form on the mod's page on GitHub (you need an account there), and drop the zip into its field for files."
    Say 'From then on the zip is public, see above.'
    if ((Read-Host 'Open that page and the folder of the zip now? Type Y for yes') -match '^\s*(y|yes)\s*$') {
        Start-Process explorer.exe -ArgumentList ('/select,"' + $zip + '"')
        Start-Process $page
    }
}
