"""Puts the package to share together: dist/LeonidaCollectibles and its zip. usage: build_package.py. Stops if a picture got in."""
import shutil, sys, zipfile
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent)); sys.dont_write_bytecode = True   # -I leaves this folder out
import release
root = Path(__file__).resolve().parent.parent; out = root / 'dist/LeonidaCollectibles'
shutil.rmtree(out, ignore_errors=True); (out / 'installer').mkdir(parents=True)
for f in ('install.bat', 'update.bat', 'uninstall.bat', 'report.bat', 'install-linux.sh', 'README.txt', 'CREDITS.md'): shutil.copy(root / f, out / f)
for f in ('install.ps1', 'find.ps1', 'vise.ps1', 'report.ps1', 'leonidacollectibles_keys.luau', 'pictures.cs', 'pictures.txt', 'texts.cs', 'texts.txt', 'names.cs', 'names.txt'): shutil.copy(root / 'installer' / f, out / 'installer' / f)
(out / 'installer/linux').mkdir(); shutil.copy(root / 'installer/linux/extract', out / 'installer/linux')   # built by installer/linux/build.sh
shutil.copy(root / 'LICENSE.txt', out); shutil.copytree(root / 'licenses', out / 'licenses')
(out / 'scripts/leonidacollectibles_game').mkdir(parents=True)
for f in ('leonidacollectibles.luau', 'leonidacollectibles_map.luau', 'completionist.luau', 'completionist_map.luau'): shutil.copy(root / 'scripts' / f, out / 'scripts')
BAKED = {f'leonidacollectibles_{n}.luau' for n in 'activities animals codes data extra lists marks more places'.split()}   # the mod reads leonidacollectibles_entries_* instead (bake_entries.py)
shutil.copytree(root / 'scripts/lib', out / 'scripts/lib', ignore=lambda d, names: [n for n in names if release.out(n) or n in BAKED])
(out / 'scripts/lib/leonidacollectibles_langs.luau').write_text(release.langs((root / 'scripts/lib/leonidacollectibles_langs.luau').read_text(encoding='utf-8')), encoding='utf-8', newline='\n')
shutil.copy(root / 'scripts/leonidacollectibles_game/row.png', out / 'scripts/leonidacollectibles_game')   # our own drawing
(out / 'plugins').mkdir(); shutil.copy(root / 'addon/leonida_collectibles_addon.asi', out / 'plugins')   # the add-on: a program with a source of its own (addon/)
OURS = {'leonida_collectibles_addon.asi', 'leonidacollectibles_art.png', 'row.png', 'extract'}
own = out / 'scripts/lib/leonidacollectibles_own.luau'
assert not own.exists(), 'leonidacollectibles_own.luau is for one player only'
assert not (out / 'scripts/lib/leonidacollectibles_keys.luau').exists(), 'the keybind file is only copied by install.ps1, when there is none'
assert not [f for n in ('about', 'game') for f in (out / 'scripts/lib').glob(f'leonidacollectibles_{n}_*')], "the game's own texts stay on the player's computer"
import re
said = (out / 'scripts/leonidacollectibles.luau').read_text(encoding='utf-8')
v = re.findall(r'name = "Leonida Collectibles", fixed = true, icon = "book", value = "(\d+\.\d+\.\d+)"', said)
assert len(v) == 1 and f'version = "{v[0]}"' in said, 'update.bat could not tell the version'
assert f'value = "{v[0]}"' in (out / 'scripts/completionist.luau').read_text(encoding='utf-8'), 'nor could the update.bat of 1.2.2'
have = {p.stem for p in (out / 'scripts').rglob('*.luau')} | {'ui_kit', 'ui_kit_input', 'ui_kit_draw', 'game_ui', 'leonidacollectibles_own', 'leonidacollectibles_keys', 'leonidacollectibles_files'}   # VISE's, and the player's
for p in (out / 'scripts').rglob('*.luau'):
    for n in re.findall(r'(?:require\(|pcall\(require, )"([^"]+)"\)', p.read_text(encoding='utf-8')): assert n in have or n.startswith('completionist_'), f'{p.name} asks for {n}, which is not in the package'
assert b'\r' not in (out / 'install-linux.sh').read_bytes(), 'install-linux.sh needs LF line endings'
files = sorted(p for p in out.rglob('*') if p.is_file())
odd = [p.name for p in files if p.suffix not in ('.luau', '.txt', '.md', '.bat', '.ps1', '.cs', '.sh') and p.name not in OURS]
assert not odd, odd
for p in files:
    if p.suffix in ('.luau', '.txt', '.md', '.ps1', '.cs'): assert 'C:\\Users' not in p.read_text(encoding='utf-8') and 'C:/Users' not in p.read_text(encoding='utf-8'), p
with zipfile.ZipFile(out.with_suffix('.zip'), 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for p in files:
        info = zipfile.ZipInfo.from_file(p, p.relative_to(out.parent)); info.compress_type = zipfile.ZIP_DEFLATED
        info.create_system = 3; info.external_attr = (0o100755 if p.name in ('install-linux.sh', 'extract') else 0o100644) << 16   # a double-click starts it on Linux
        z.writestr(info, p.read_bytes(), compresslevel=9)
print(len(files), 'files,', out.with_suffix('.zip').stat().st_size // 1024, 'KB')
