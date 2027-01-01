"""Puts the package to share together: dist/LeonidaCollectibles and dist/LeonidaCollectibles-<version>.zip. usage: build_package.py. Stops if a picture got in."""
import shutil, sys, zipfile
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent)); sys.dont_write_bytecode = True   # -I leaves this folder out
import release
root = Path(__file__).resolve().parent.parent; out = root / 'dist/LeonidaCollectibles'
shutil.rmtree(out, ignore_errors=True); (out / 'installer').mkdir(parents=True)
for f in ('install.bat', 'update.bat', 'uninstall.bat', 'report.bat', 'README.txt', 'CREDITS.md'): shutil.copy(root / f, out / f)
for f in ('install.ps1', 'find.ps1', 'vise.ps1', 'report.ps1', 'leonidacollectibles_keys.luau', 'pictures.cs', 'pictures.txt', 'texts.cs', 'texts.txt', 'names.cs', 'names.txt'): shutil.copy(root / 'installer' / f, out / 'installer' / f)
shutil.copy(root / 'LICENSE.txt', out); shutil.copytree(root / 'licenses', out / 'licenses')
(out / 'scripts/leonidacollectibles_game').mkdir(parents=True)
for f in ('leonidacollectibles.luau', 'leonidacollectibles_map.luau', 'completionist.luau', 'completionist_map.luau'): shutil.copy(root / 'scripts' / f, out / 'scripts')
BAKED = {f'leonidacollectibles_{n}.luau' for n in 'activities animals codes data extra finds finds2 finds3 hints lists marks more places services'.split()} | (set() if 'parts.MET = true' in (root / 'scripts/leonidacollectibles.luau').read_text(encoding='utf-8') else {'leonidacollectibles_met.luau'})   # the mod reads leonidacollectibles_entries_* instead (bake_entries.py)
shutil.copytree(root / 'scripts/lib', out / 'scripts/lib', ignore=lambda d, names: [n for n in names if release.out(n) or n in BAKED])
(out / 'scripts/lib/leonidacollectibles_langs.luau').write_text(release.langs((root / 'scripts/lib/leonidacollectibles_langs.luau').read_text(encoding='utf-8')), encoding='utf-8', newline='\n')
shutil.copy(root / 'scripts/leonidacollectibles_game/row.png', out / 'scripts/leonidacollectibles_game')   # our own drawing
(out / 'plugins').mkdir(); shutil.copy(root / 'addon/leonida_collectibles_addon.asi', out / 'plugins')   # the add-on: a program with a source of its own (addon/)
OURS = {'leonida_collectibles_addon.asi', 'leonidacollectibles_art.png', 'row.png'}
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
files = sorted(p for p in out.rglob('*') if p.is_file())
OURS |= {p.name for p in (root / 'scripts/lib').glob('leonidacollectibles_big_*.png')}   # tools/build_big_icons.py
odd = [p.name for p in files if p.suffix not in ('.luau', '.txt', '.md', '.bat', '.ps1', '.cs') and p.name not in OURS]
assert not odd, odd
for p in files:
    if p.suffix in ('.luau', '.txt', '.md', '.ps1', '.cs'): assert 'C:\\Users' not in p.read_text(encoding='utf-8') and 'C:/Users' not in p.read_text(encoding='utf-8'), p
assert (root / 'version.txt').read_text(encoding='utf-8').strip() == v[0], 'version.txt and the mod have different versions: run build_mod.py'
for p in out.parent.glob('LeonidaCollectibles*.zip'): p.unlink()
pack = out.parent / f'LeonidaCollectibles-{v[0]}.zip'   # the folder in it keeps its name: update.bat looks for that one
# One date for all files: the same source gives the same files in the zip, here and on GitHub. Only the compression depends on Python's zlib.
with zipfile.ZipFile(pack, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for p in files:
        info = zipfile.ZipInfo(p.relative_to(out.parent).as_posix(), (2027, 1, 1, 0, 0, 0)); info.compress_type = zipfile.ZIP_DEFLATED
        info.create_system = 3; info.external_attr = 0o100644 << 16
        z.writestr(info, p.read_bytes(), compresslevel=9)
print(pack.name, len(files), 'files,', pack.stat().st_size // 1024, 'KB')
