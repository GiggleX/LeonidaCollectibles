"""What update.bat decides: installer/install.ps1 -Update with a made-up GitHub, and a stand-in for the new version's installer. Needs PowerShell
(powershell or pwsh) and is left out without it. python -X utf8 -I tests/test_updater.py"""
import hashlib, json, os, re, shutil, subprocess, sys, tempfile, zipfile
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
SHELL = os.environ.get('PWSH') or shutil.which('powershell') or shutil.which('pwsh')
PAGE = 'https://github.com/GiggleX/LeonidaCollectibles/releases'
MAIN = '{ name = "Leonida Collectibles", fixed = true, icon = "book", value = "%s" }\n'
# Functions come before programs of the same name, so these are what install.ps1 calls.
STUB = r'''
param($Script, $Target, $MadeZip, $Answer, $Ran)
function Invoke-RestMethod { Get-Content -LiteralPath $Answer -Raw | ConvertFrom-Json }
function Invoke-WebRequest { param($Uri, $OutFile, $UserAgent, $TimeoutSec, [switch]$UseBasicParsing) Copy-Item -LiteralPath $MadeZip -Destination $OutFile }
function powershell { Set-Content -LiteralPath $Ran -Value ($args -join ' '); $global:LASTEXITCODE = 0 }
function Get-Process { }
$more = @{ Target = $Target }
& $Script -Update -Quiet @more
exit $LASTEXITCODE
'''

def update(have, newest, files=(), listed=None, main='leonidacollectibles.luau'):
    """files: the pictures that are there. listed: what the installer's list has, or None without a list. Returns what was said, and if the installer ran."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); t = d / 'loader'; lib = t / 'scripts' / 'lib'; game = t / 'scripts' / 'leonidacollectibles_game'; lib.mkdir(parents=True); game.mkdir()
        (t / 'vise_core.dll').write_bytes(b''); (t / 'vise.log').write_text('')
        if main: (t / 'scripts' / main).write_text(MAIN % have)
        for f in files: (game / f).write_bytes(b'x')
        if listed is not None: (lib / 'leonidacollectibles_files.txt').write_text('\n'.join(['leonidacollectibles.luau', *('leonidacollectibles_game\\' + f for f in listed)]) + '\n')
        z = d / 'new.zip'
        with zipfile.ZipFile(z, 'w') as out:
            out.writestr('LeonidaCollectibles/installer/install.ps1', ''); out.writestr('LeonidaCollectibles/scripts/leonidacollectibles.luau', MAIN % newest)
        name = f'LeonidaCollectibles-{newest}.zip'
        (d / 'answer.json').write_text(json.dumps(dict(tag_name='v' + newest, assets=[dict(name=name, size=z.stat().st_size, browser_download_url=f'{PAGE}/download/v{newest}/{name}', digest='sha256:' + hashlib.sha256(z.read_bytes()).hexdigest())])))
        own = d / 'own'; shutil.copytree(ROOT / 'installer', own / 'installer', ignore=shutil.ignore_patterns('linux')); (d / 'stub.ps1').write_text(STUB)   # without an install.bat next to it: nothing is renewed here
        r = subprocess.run([SHELL, '-NoProfile', *(['-ExecutionPolicy', 'Bypass'] if os.name == 'nt' else []), '-File', str(d / 'stub.ps1'), str(own / 'installer' / 'install.ps1'), str(t), str(z), str(d / 'answer.json'), str(d / 'ran.txt')], capture_output=True, text=True, timeout=120)
        said = r.stdout + r.stderr; ran = (d / 'ran.txt').read_text() if (d / 'ran.txt').exists() else ''
        assert not ran or '-Target' in ran and str(t) in ran and '-Quiet' in ran, ran
        return said, bool(ran)
TWO = ('a.jpg', 'row.png')
def check(want, words, *a, **k): said, ran = update(*a, **k); assert ran is want and words in re.sub(r'\s+', ' ', said), said

def test_a_newer_version(): check(True, 'Installing version 9.0.1', '9.0.0', '9.0.1', TWO, TWO)   # its installer takes all pictures out again
def test_nothing_to_do(): check(False, 'There is nothing to do', '9.0.1', '9.0.1', TWO, TWO)
def test_pictures_are_missing(): check(True, 'pictures are missing (1)', '9.0.1', '9.0.1', ('row.png',), TWO)
def test_all_pictures_are_missing(): check(True, 'pictures are missing (2)', '9.0.1', '9.0.1', (), TWO)
def test_copied_by_hand():   # no list: the same version again, or the newer one
    check(True, 'was not installed by install.bat', '9.0.1', '9.0.1', ('row.png',)); check(True, 'Installing version 9.0.1', '9.0.0', '9.0.1')
def test_never_an_older_one(): check(False, 'There is nothing to do', '9.0.2', '9.0.1', (), TWO)
def test_not_this_mod(): check(False, 'was not installed there by install.bat', '9.0.1', '9.0.1', main=None); check(False, 'was not installed there by install.bat', '9.0.1', '9.0.1', main='completionist.luau')   # the second is a CompletionistVI

if __name__ == '__main__':
    if not SHELL: print('left out: no PowerShell here'); sys.exit(0)
    bad = 0
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f):
            try: f(); print('ok  ', n)
            except Exception as e: bad += 1; print('FAIL', n, type(e).__name__, str(e)[-900:])
    sys.exit(bad > 0)
