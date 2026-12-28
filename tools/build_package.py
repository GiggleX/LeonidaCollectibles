"""Puts the package to share together: dist/LeonidaCollectibles and its zip. usage: build_package.py. Stops if a picture got in."""
import shutil, zipfile
from pathlib import Path
root = Path(__file__).resolve().parent.parent; out = root / 'dist/LeonidaCollectibles'
shutil.rmtree(out, ignore_errors=True); (out / 'installer').mkdir(parents=True)
for f in ('install.bat', 'update.bat', 'uninstall.bat', 'report.bat', 'README.txt', 'CREDITS.md'): shutil.copy(root / f, out / f)
for f in ('install.ps1', 'find.ps1', 'vise.ps1', 'report.ps1', 'completionist_keys.luau', 'pictures.cs', 'pictures.txt', 'texts.cs', 'texts.txt'): shutil.copy(root / 'installer' / f, out / 'installer' / f)
shutil.copy(root / 'LICENSE.txt', out); shutil.copytree(root / 'licenses', out / 'licenses')
(out / 'scripts/completionist_game').mkdir(parents=True)
for f in ('completionist.luau', 'completionist_map.luau'): shutil.copy(root / 'scripts' / f, out / 'scripts')
shutil.copytree(root / 'scripts/lib', out / 'scripts/lib')
shutil.copy(root / 'scripts/completionist_game/row.png', out / 'scripts/completionist_game')   # our own drawing
OURS = {'completionist_art.png', 'row.png'}
own = out / 'scripts/lib/completionist_own.luau'
assert not own.exists(), 'completionist_own.luau is for one player only'
assert not (out / 'scripts/lib/completionist_keys.luau').exists(), 'the keybind file is only copied by install.ps1, when there is none'
assert not list((out / 'scripts/lib').glob('completionist_about_*')), "the game's own texts stay on the player's computer"
import re
said = (out / 'scripts/completionist.luau').read_text(encoding='utf-8')
v = re.findall(r'name = "Leonida Collectibles", fixed = true, icon = "book", value = "(\d+\.\d+\.\d+)"', said)
assert len(v) == 1 and f'version = "{v[0]}"' in said, 'update.bat could not tell the version'
files = sorted(p for p in out.rglob('*') if p.is_file())
odd = [p.name for p in files if p.suffix not in ('.luau', '.txt', '.md', '.bat', '.ps1', '.cs') and p.name not in OURS]
assert not odd, odd
for p in files:
    if p.suffix in ('.luau', '.txt', '.md', '.ps1', '.cs'): assert 'C:\\Users' not in p.read_text(encoding='utf-8') and 'C:/Users' not in p.read_text(encoding='utf-8'), p
with zipfile.ZipFile(out.with_suffix('.zip'), 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for p in files: z.write(p, p.relative_to(out.parent))
print(len(files), 'files,', out.with_suffix('.zip').stat().st_size // 1024, 'KB')
