"""Makes the two picture lists from picture_keys.tsv: installer/pictures.txt (which pictures install.bat takes out of the
player's own game, and their size) and scripts/lib/leonidacollectibles_pictures.luau (which spot shows which picture).
usage: build_gamepics.py. No picture is part of either."""
import hashlib
from pathlib import Path
root = Path(__file__).resolve().parent.parent
SIZE = dict(card='286 400')   # the pack squeezes them all into 2:1 or 1:2; this is their real shape
rows = [l.split('\t') for l in (root / 'tools/picture_keys.tsv').read_text(encoding='utf-8').splitlines() if l[0] != '#']
name = lambda key: key[1:] if key[0] == '#' else hashlib.md5(key.encode()).hexdigest()[:16]
pics = {}
for spot, cat, key in rows:
    size = SIZE.get(cat, '512 288')
    assert pics.setdefault(name(key), (key, size)) == (key, size), key
(root / 'installer/pictures.txt').write_text(''.join(f'{n} {size} {key}\n' for n, (key, size) in sorted(pics.items())), encoding='utf-8', newline='\n')
(root / 'scripts/lib/leonidacollectibles_pictures.luau').write_text('-- Made by tools/build_gamepics.py: the picture of a spot, taken out of the player\'s own game by install.bat.\n-- One text, looked through when a picture is wanted: a small one for each spot takes four times the memory.\nreturn { text = "\\n' + ''.join(f'{s} {name(k)} {SIZE.get(c, "512 288")}\\n' for s, c, k in rows) + '" } :: { [string]: string }\n', encoding='utf-8', newline='\n')
print(len(rows), 'spots,', len(pics), 'pictures')
