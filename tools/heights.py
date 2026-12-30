"""Heights for the places whose own height isn't known (0 in the lists): that of the closest place with a known one, if it is at most 60 m away. Only the teleport
uses them. Fishing spots and fish keep 0, the water. Writes `heights` into leonidacollectibles_added.luau; run it after build_added.py."""
import math, re
from pathlib import Path
lib = Path(__file__).resolve().parent.parent / 'scripts/lib'; out = lib / 'leonidacollectibles_added.luau'; spots = {}
for f in sorted(lib.glob('leonidacollectibles_*.luau')):
    if f == out: continue
    for m in re.finditer(r'^\s*\{ "([^"]+)", (-?[\d.]+), (-?[\d.]+), (-?[\d.]+)', f.read_text(encoding='utf-8'), re.M): spots[m[1]] = tuple(map(float, m.groups()[1:]))
known = [s for s in spots.values() if s[2] > 0]; got, far = {}, []
for i, (x, y, z) in sorted(spots.items()):
    if z != 0 or i.startswith(('fishing', 'f-')): continue
    near = min(known, key=lambda s: math.hypot(s[0] - x, s[1] - y))
    if math.hypot(near[0] - x, near[1] - y) <= 60: got[i] = near[2]
    else: far.append(i)
text = re.sub(r'(?m)^heights = \{.*\n', '', out.read_text(encoding='utf-8')); assert text.count('\nplaces = {\n') == 1
out.write_text(text.replace('\nplaces = {\n', '\nheights = { ' + ', '.join(f'["{i}"] = {z:g}' for i, z in got.items()) + ' }, -- for the teleport: of the closest place, tools/heights.py\nplaces = {\n'), encoding='utf-8', newline='\n')
print(len(got), 'heights,', len(far), 'places without one')
