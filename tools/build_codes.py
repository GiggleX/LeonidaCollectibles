"""The game's own item code for each flamingo, hoop, doubloon and hideout watch of CompletionistVI, so they tick one by one.
usage: build_codes.py <CompletionistVI/scripts/lib> <Save Garage folder> [JSON with the game's own places: [[code, x, y], ...]]
Codes: Save Garage by NotHGM (GPL-3.0, so the file made here is too). Places: GTAVIMap by jeanropke, as in Save Garage's
ui/map/places.json, and the game itself."""
import json, math, re, sys
from pathlib import Path
lib, sg = map(Path, sys.argv[1:3])
def joaat(s):
    h = 0
    for c in s.lower().encode(): h = (h + c) & 0xffffffff; h = (h + (h << 10)) & 0xffffffff; h ^= h >> 6
    h = (h + (h << 3)) & 0xffffffff; h ^= h >> 11; return (h + (h << 15)) & 0xffffffff
src = (sg / 'engine/collectibles2.py').read_text(encoding='utf-8')
suffixes = ' '.join(re.findall(r"'([^']*)'", re.search(r'^FLAMINGO_SUFFIXES = \((.*?)\)\.split', src, re.M | re.S)[1])).split()
family = dict(flamingo={joaat('pinkflamingoslocation' + s) for s in suffixes}, hoop={joaat(f'basketballhoop{n}') for n in range(100)}, doubloon={joaat(f'golddoubloonlocation{n:03}') for n in range(1, 100)})
pts = json.loads((sg / 'ui/map/places.json').read_text(encoding='utf-8'))['pts']
def keyed(cat, name): return [(joaat(name(n)), *pts[cat]['p'][3 * int(i):3 * int(i) + 2]) for i, n in pts[cat]['k'].items()]
at = dict(flamingo=[], hoop=keyed('hoops', lambda n: f'basketballhoop{n}'), doubloon=keyed('doubloons', lambda n: f'golddoubloonlocation{n:03}'))
for h, x, y in (json.loads(Path(sys.argv[3]).read_text(encoding='utf-8')) if len(sys.argv) > 3 else []):
    for lid, codes in family.items():
        if h in codes: at[lid] = [r for r in at[lid] if r[0] != h] + [(h, x, y)]
out = ['-- Made by tools/build_codes.py: [spot] = the game\'s code of the item there.', '-- Codes: Save Garage by NotHGM. Licence: GPL-3.0. Places: GTAVIMap by jeanropke and the game.', 'return { {']
text = (lib / 'leonidacollectibles_data.luau').read_text(encoding='utf-8') + (lib / 'leonidacollectibles_activities.luau').read_text(encoding='utf-8')
def spots(lid):
    part = text.split(f'id = "{lid}"', 1)[1].split('\n{ id = ', 1)[0].split('\n    { id = ', 1)[0]
    return [(a, float(x), float(y), n) for a, x, y, n in re.findall(r'^\{ "([^"]+)", (-?[\d.]+), (-?[\d.]+),(?:[^"\n]*"([^"]*)")?', part, re.M)]
for lid, ids in at.items():
    mine = spots(lid); A, H, d = set(), set(), []
    for dist, a, h in sorted((math.hypot(x - u, y - v), a, h) for a, x, y, _ in mine for h, u, v in ids if math.hypot(x - u, y - v) < 40):
        if a not in A and h not in H: A.add(a); H.add(h); d.append(dist); out.append(f'["{a}"] = 0x{h:08x},')
    print(lid, len(mine), 'spots,', len(ids), 'codes with a place,', len(d), 'paired', f'median {d[len(d)//2]:.1f} m, worst {d[-1]:.1f} m' if d else '')
# the watches of eight hideouts: the spot has the hideout's name
gangs = dict(re.findall(r"'(\w+)': \(\d+, '([^']*)'\)", (sg / 'engine/gangs.py').read_text(encoding='utf-8')))
n = 0
for owner, w in re.findall(r"\('(\w+)', '(\w+\d{3})'\)", re.search(r'^HIDEOUT_WATCHES = \((.*?)\)\)$', src, re.M | re.S)[0]):
    for a, x, y, name in spots('watch'):
        if name.endswith(' - ' + gangs[owner]): out.append(f'["{a}"] = 0x{joaat("watch" + w):08x},'); n += 1
print('watches', n)
(Path(__file__).resolve().parent.parent / 'scripts/lib/leonidacollectibles_codes.luau').write_text('\n'.join(out) + '\n} :: { [string]: number } }\n', encoding='utf-8', newline='\n')
