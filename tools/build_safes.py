"""Which safes belong to which gang operation, bank or store -> scripts/lib/leonidacollectibles_safes.luau. usage: build_safes.py
Made from the places in the lists and from what has to be taken there (leonidacollectibles_needs). A safe is only linked when there is no doubt: as many
safes as the place needs are close to it, and the next safe is at least 40 metres further away. For a gang operation the game itself says it: each of its
tasks has an area, and GANGS holds the safes inside these areas (game files, compared on 1 January 2027)."""
import math, re
from pathlib import Path
lib = Path(__file__).resolve().parent.parent / 'scripts/lib'; NEAR, GANG, GAP = 35, 50, 40
lists = {}
for f in ('data', 'extra', 'activities', 'more', 'lists', 'added'):
    cur = None
    for line in (lib / f'leonidacollectibles_{f}.luau').read_text(encoding='utf-8').splitlines():
        h = re.search(r'\{ id = "(\w+)", name = "', line)
        if h: cur = h[1]
        m = re.match(r'\s*\{ "([^"]+)", (-?[\d.]+), (-?[\d.]+), (-?[\d.]+)', line)
        if m: lists.setdefault(cur, {})[m[1]] = tuple(map(float, m.groups()[1:3]))   # some places have no height
GANGS = {   # the Weed Grow is not here: one of its two areas holds two entries, for one safe in two states (ALSO in leonidacollectibles_jobs)
    'g--3497--4468': 'v3262d5fa28aa4cc4 vd4d2b7960994253c', 'g--3033--4106': 'v4f9c291a3806b37f', 'g--4588--2922': 'vec99827a6199ce17',
    'g--983-1493': 'va2c81f3c409e4b57', 'g--5295--1202': 'v5444c8ac7b2a57a8', 'g--3382-2816': 'v4413b01a02070e69', 'g--6875-3925': 'v30ad574c26d68789'}
needs = dict(re.findall(r'\\n([gr]-\S+) ((?:[^\\"])*)', (lib / 'leonidacollectibles_needs.luau').read_text(encoding='utf-8')))
EACH = dict(payday='c |s ', smash='d |k ')   # as in leonidacollectibles_jobs
safes = {**lists['safe'], **lists['safeb']}; out, left = {}, []
for cat in ('gang', 'bank', 'payday', 'smash', 'stickup', 'drivethru'):
    for spot, at in lists[cat].items():
        n = 0
        for one in needs.get(spot, EACH.get(cat, '')).split('|'):
            if one[:1] in ('s', 'k') and one[:1]: n += int((re.findall(r'\d+', one) or ['1'])[0])
        if n == 0: continue
        if spot in GANGS: out[spot] = GANGS[spot].split(); assert len(out[spot]) == n; continue
        near = sorted((math.dist(at, p), i) for i, p in safes.items())[:n + 1]
        if near[n - 1][0] <= (GANG if cat == 'gang' else NEAR) and near[n][0] - near[n - 1][0] >= GAP: out[spot] = [i for _, i in near[:n]]
        else: left.append(spot)
text = ''.join(f'    ["{k}"] = "{" ".join(v)}",\n' for k, v in out.items())
(lib / 'leonidacollectibles_safes.luau').write_text('-- The safes of a gang operation, bank or store, where only they can be meant. Made by tools/build_safes.py.\nreturn {\n' + text + '}\n', encoding='utf-8', newline='\n')
print(len(out), 'places with', len({i for v in out.values() for i in v}), 'safes; not certain:', len(left), left)
