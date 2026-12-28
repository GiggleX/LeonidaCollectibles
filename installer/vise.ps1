# EXPERIMENTAL: puts VISE into a mod loader that has none. Used by install.ps1, only after the player said yes.
# It gets the newest release from VISE's own page on GitHub, checks it, and lets VISE's own installer do the work.
# VISE (VI Script Extender) is by letilav0 and is not part of this mod. Gives back the folder VISE went into, or nothing.
$visePage = 'https://github.com/letilav0/VISE/releases'

function Find-Vise($d) {
    if (Test-Loader $d) { return $d }
    foreach ($n in 'bin', 'native') { if (Test-Loader (Join-Path $d $n)) { return Join-Path $d $n } }
    $x = Get-ChildItem -LiteralPath $d -Filter 'vise_core.dll' -File -Recurse -Depth 3 -ErrorAction SilentlyContinue | Where-Object { Test-Loader $_.DirectoryName } | Select-Object -First 1
    if ($x) { $x.DirectoryName }
}

function Install-Vise($dir, $zip) {
    $byHand = "`nYou can install VISE yourself: $visePage (the file VISE-Runner-Bundle-...-windows-x64.zip, then Install-VISE.cmd in it).`nAfter that, start this install.bat again."
    if ($dir -match '[%"!]') { Stop-Here "This step can't work with a % or ! in the folder's name.$byHand" }
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('collectibles-vise-' + [Guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $tmp
    try {
        if (-not $zip) {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            $ProgressPreference = 'SilentlyContinue'
            try { $r = Invoke-RestMethod -Uri 'https://api.github.com/repos/letilav0/VISE/releases/latest' -UserAgent 'LeonidaCollectibles-install' -TimeoutSec 30 } catch { Stop-Here "GitHub could not be asked for VISE: $($_.Exception.Message)`nNothing was changed.$byHand" }
            $a = @($r.assets | Where-Object { $_.name -match '^VISE-Runner-Bundle-\d+\.\d+\.\d+-windows-x64\.zip$' }) | Select-Object -First 1
            if (-not $a -or -not "$($a.browser_download_url)".StartsWith("$visePage/download/") -or "$($a.digest)" -notmatch '^sha256:([0-9a-f]{64})$') { Stop-Here "VISE's newest release has no file this script can check.`nNothing was changed.$byHand" }
            $sum = $Matches[1]
            $zip = Join-Path $tmp 'vise.zip'
            Say "Getting $($a.name) ($([math]::Round($a.size / 1MB)) MB) from $visePage ..."
            try { Invoke-WebRequest -Uri $a.browser_download_url -OutFile $zip -UserAgent 'LeonidaCollectibles-install' -TimeoutSec 900 -UseBasicParsing } catch { Stop-Here "The download did not work: $($_.Exception.Message)`nNothing was changed.$byHand" }
            if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $sum) { Stop-Here "The download is not what GitHub says it should be.`nNothing was changed.$byHand" }
        }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $out = Join-Path $tmp 'x'
        try {
            $z = [IO.Compression.ZipFile]::OpenRead($zip)
            try { $odd = @($z.Entries | Where-Object { $_.FullName -match '(^|[\\/])\.\.([\\/]|$)|:|^[\\/]' }) } finally { $z.Dispose() }
            if ($odd) { throw 'it has files with odd names' }
            [IO.Compression.ZipFile]::ExtractToDirectory($zip, $out)
        } catch { Stop-Here "VISE's package could not be opened: $($_.Exception.GetBaseException().Message)`nNothing was changed.$byHand" }
        $cmd = Get-ChildItem -LiteralPath $out -Filter 'Install-VISE.cmd' -File -Recurse -Depth 1 | Select-Object -First 1
        if (-not $cmd) { Stop-Here "VISE's own installer is not in the package.`nNothing was changed.$byHand" }
        Say "`n---- VISE's own installer ----"
        # Without its trainer menu: this mod doesn't need it. VISE checks its files and the folder, and keeps copies of files it replaces.
        $p = Start-Process -FilePath $env:ComSpec -ArgumentList ('/d /s /c ""' + $cmd.FullName + '" /install "' + $dir.TrimEnd('\') + '" --no-trainer"') -NoNewWindow -PassThru
        $null = $p.Handle   # or the exit code gets lost
        $p.WaitForExit()
        Say "---- back to Leonida Collectibles ----`n"
        if ($p.ExitCode -ne 0) { Stop-Here "VISE's installer stopped (code $($p.ExitCode)); what it says is above. This mod was not installed.`nIf an antivirus took a file away, please don't turn it off for this: ask on VISE's page first.$byHand" }
    } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    $at = Find-Vise $dir
    if (-not $at) { Stop-Here "VISE says it is installed, but not in $dir.`nPlease start this install.bat again and pick the folder it names above." }
    return $at
}
