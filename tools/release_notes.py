"""Prints the notes of a version: its part of CHANGELOG.md. usage: release_notes.py v1.0.0. Stops if the version is not in there,
not the one in version.txt, or not the one the menu shows."""
import re, sys
from pathlib import Path
root = Path(__file__).resolve().parent.parent; tag = sys.argv[1]
if not re.fullmatch(r'v\d+\.\d+\.\d+', tag): sys.exit(f'{tag}: a version looks like v1.0.0')
ours = (root / 'version.txt').read_text(encoding='utf-8').strip()
if tag != 'v' + ours: sys.exit(f'{tag}: version.txt says {ours}')
menu = (root / 'scripts/completionist.luau').read_text(encoding='utf-8')
if f'name = "Leonida Collectibles", fixed = true, icon = "book", value = "{ours}"' not in menu: sys.exit(f'The menu does not show {ours}: run build_mod.py')
parts = re.split(r'^## +', (root / 'CHANGELOG.md').read_text(encoding='utf-8'), flags=re.M)[1:]
notes = {p.split()[0]: p.partition('\n')[2].strip() for p in parts if p.strip()}
if not notes.get(tag[1:]): sys.exit(f'CHANGELOG.md has nothing about {tag[1:]}')
print(notes[tag[1:]] + '\n\n**Install:** close the game, unzip `LeonidaCollectibles.zip` anywhere and double-click `install.bat`. Needs game version 1.0.2.1 and VISE 1.0.1 or newer. VISE 1.1.0 is recommended, because this version was only tested on it.')
