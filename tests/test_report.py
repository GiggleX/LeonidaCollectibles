"""report.bat's question: the numbers choose what goes into the zip. Runs the real script on a made-up folder; Windows only."""
import os, subprocess, sys, tempfile, time, zipfile
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
SAVE, LOG, OWN, KEYS = 'SARC0015-save.bin', 'vise.log', 'leonidacollectibles.json', 'leonidacollectibles_keys.luau'

def run(answers=None, *more):
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d:
        d = Path(d); mod = d / 'Loader'; out = d / 'out'; out.mkdir()
        save = mod / 'data/7952987A/saves/a/b/SARC0015/v1/0'
        for f, text in ((mod / 'vise_core.dll', 'x'), (mod / 'vise.log', 'the log'), (mod / 'scripts/.data' / OWN, '{}'), (mod / 'scripts/lib' / KEYS, 'return {}'), (save, 'the save')):
            f.parent.mkdir(parents=True, exist_ok=True); f.write_text(text)
        later = time.time() + 86400; os.utime(save, (later, later))   # the newest, whatever this PC has
        r = subprocess.run(['powershell', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', str(ROOT / 'installer/report.ps1'), '-Target', str(mod), '-Out', str(out), *more],
            input='\n'.join(answers or []) + '\n', capture_output=True, text=True, errors='replace', timeout=90, env={**os.environ, 'LOCALAPPDATA': str(d), 'APPDATA': str(d)})
        zips = list(out.glob('*.zip')); assert len(zips) <= 1
        if not zips: return None, r.stdout
        with zipfile.ZipFile(zips[0]) as z: return {n: z.read(n).decode() for n in z.namelist()}, r.stdout

def test_only_the_log():   # as the first player took it: the number of vise.log means vise.log alone
    files, said = run(['2', '', 'n']); assert files == {LOG: 'the log'}, (files, said)
    goes, stays = said.index('This goes into the zip:'), said.index('This stays out:'); assert goes < said.index(LOG + ': ', goes) < stays < said.index(SAVE + ': a copy of your savegame (autosave)', stays), said
    assert SAVE not in said[said.index('In it:'):]
def test_some(): assert set(run(['2,3', 'y', 'n'])[0]) == {LOG, OWN} and set(run([' 4 2 ', '', 'n'])[0]) == {LOG, KEYS}
def test_all():
    files, said = run(['', '', 'n']); assert set(files) == {SAVE, LOG, OWN, KEYS} and 'This stays out:' not in said
    end = said[said.index('In it:'):]; assert SAVE + ': a copy of your savegame (autosave)' in end and all(n + ': ' in end for n in files), end
def test_no(): assert run(['n'])[0] is None and run(['2', 'n'])[0] is None
def test_again():
    files, said = run(['1', 'c', '2', '', 'n']); assert set(files) == {LOG}, said
    files, said = run(['7', '3', '', 'n']); assert set(files) == {OWN} and '"7" is none of the numbers above.' in said
def test_skip():   # for scripts: these stay out
    assert set(run(None, '-Quiet', '-Skip', '1,3')[0]) == {LOG, KEYS} and set(run(None, '-Quiet')[0]) == {SAVE, LOG, OWN, KEYS}
    assert run(None, '-Quiet', '-Skip', '9')[0] is None and run(None, '-Quiet', '-Skip', '1,2,3,4')[0] is None

if __name__ == '__main__':
    if sys.platform != 'win32': print('only on Windows'); sys.exit()
    for name, test in list(globals().items()):
        if name.startswith('test_'): test(); print('ok', name)
