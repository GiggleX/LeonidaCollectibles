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
# Measured in the game on 2026-12-31: the lowest ground there and 0.3 m more. For a store that is its floor, not the roof
OWN = {'g--4492--4444': 1.0, 'g--5295--1202': 38.2, 'k4df16adf': 2.2, 'r-03040242': 3.3, 'r-5ff9fcd3': 3.7, 'r-779f8d42': 7.9, 'r-7ce0aade': 3.7, 'r-83fed7a1': 2.8, 'r-a392952e': 2.6, 'r-ada38d42': 4.3, 'r-d62ec2ce': 89.9, 'r-d8d1e843': 3.8, 'r-d8e7cb0b': 2.6, 'r-e84c867e': 27.7, 'r-ffb6d4a4': 10.7, 's2d4db59c': 11.6, 's76148139': 34.4, 's7decaf49': 2.9, 'sb65abcdc': 3.2, 'sb8cca887': 1.1, 'sd37218a0': 23.6, 'sd62e9f2a': 101.1, 'sf2756387': 43.8}
# Measured as well: only the bottom of the sea below the bridge. The teleport keeps 0, the water
SEA = ['s23d52189', 's767b1717', 's78204b07', 's9a614ff8', 'sb214522d', 'sc02d017c']
assert not set(OWN) - set(far), set(OWN) - set(far); got = dict(sorted({**got, **OWN}.items())); far = [i for i in far if i not in OWN and i not in SEA]
text = re.sub(r'(?m)^heights = \{.*\n', '', out.read_text(encoding='utf-8')); assert text.count('\nplaces = {\n') == 1
out.write_text(text.replace('\nplaces = {\n', '\nheights = { ' + ', '.join(f'["{i}"] = {z:g}' for i, z in got.items()) + ' }, -- for the teleport: of the closest place, tools/heights.py\nplaces = {\n'), encoding='utf-8', newline='\n')
print(len(got), 'heights,', len(far), 'places without one:', *far)
