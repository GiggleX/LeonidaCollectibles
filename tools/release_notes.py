"""Prints the notes of a version: its part of CHANGELOG.md. usage: release_notes.py v1.0.0. Stops if the version is not in there,
not the one in version.txt, or not the one the menu shows."""
import re, sys
from pathlib import Path
root = Path(__file__).resolve().parent.parent; tag = sys.argv[1]
if not re.fullmatch(r'v\d+\.\d+\.\d+', tag): sys.exit(f'{tag}: a version looks like v1.0.0')
ours = (root / 'version.txt').read_text(encoding='utf-8').strip()
if tag != 'v' + ours: sys.exit(f'{tag}: version.txt says {ours}')
menu = (root / 'scripts/leonidacollectibles.luau').read_text(encoding='utf-8')
if f'name = "Leonida Collectibles", fixed = true, icon = "book", value = "{ours}"' not in menu: sys.exit(f'The menu does not show {ours}: run build_mod.py')
parts = re.split(r'^## +', (root / 'CHANGELOG.md').read_text(encoding='utf-8'), flags=re.M)[1:]
notes = {p.split()[0]: p.partition('\n')[2].strip() for p in parts if p.strip()}
if not notes.get(tag[1:]): sys.exit(f'CHANGELOG.md has nothing about {tag[1:]}')
# The message in the game shows this line (addon/src/logic.hpp, news_in; leonidacollectibles_mouse.luau, news_of): very short, one line a language.
news = re.match(r'<!-- news\n((?:[a-z]{2}: [^\n]+\n)+)-->\n', notes[tag[1:]])
if not news: sys.exit(f'CHANGELOG.md: the part of {tag[1:]} has to begin with <!-- news, a line such as "en: Fixes crashes." and -->')
lines = dict(l.split(': ', 1) for l in news[1].splitlines())
if 'en' not in lines or '"' in news[1] or len(news[1].encode()) > 1800 or any(len(t) > 80 or len(t.encode()) > 200 for t in lines.values()): sys.exit('CHANGELOG.md: the news need an English line, no " and at most 80 letters in each')
print(notes[tag[1:]] + f'\n\n**Install:** close the game, unzip `LeonidaCollectibles-{ours}.zip` anywhere and double-click `install.bat`. Requires game version 1.0.2.1 and VISE 1.1.0 or newer. The mod was tested with VISE 1.2.5.')
