"""What CompletionistVI's lists lack: standout vehicles, a few vehicles and animals, and where nearly all standouts are.
usage: build_added.py <CompletionistVI/scripts/lib> <Open GTA 6 Map locations.json>
What to add: tools/added_names.tsv. Most standouts there have no code: for those the mod gets the codes and places of their set
(tools/standout_sets.tsv, made by read_sets.py), and ticks the closest one when the game counts one of the set. Places, clues: Open GTA 6 Map (CC BY 4.0), found by name."""
import json, math, re, sys
from pathlib import Path
lib, rows_file = map(Path, sys.argv[1:3]); HERE = Path(__file__).resolve().parent; OUT = HERE.parent / 'scripts/lib'
A, B, C, D = 31.9646, -16372.07, -31.9862, 16378.67   # Open map x, y -> game x, y
lists = (lib / 'completionist_lists.luau').read_text(encoding='utf-8')
part = lambda t, i: t.split(f'id = "{i}"')[1].split('\n{ id = ')[0]
PLAIN = str.maketrans({'\u2018': "'", '\u2019': "'", '\u201c': '"', '\u201d': '"', '\u2013': '-', '\u2014': '-', '\u2026': '...', '\u00a0': ' ', '\u2192': '>'})
words = lambda s: set(re.sub(r"[^a-z0-9 ]", ' ', s.translate(PLAIN).lower().replace("'", '')).split())
q = lambda s: '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', ' ') + '"'
cars = [r for r in json.loads(rows_file.read_text(encoding='utf-8')) if r['kind'] == 'vehicle' and 'tandout' in r['type']]
for r in cars: r['at'] = (A * r['x'] + B, C * r['y'] + D)
# Open GTA 6 Map's name where it differs, and which of several places to take
ALIAS, PICK = {}, {}
for l in (HERE / 'standout_rows.tsv').read_text(encoding='utf-8').splitlines():
    if l and l[0] != '#': n, kind, v = l.split('\t'); (ALIAS if kind == 'name' else PICK)[n] = v
heights = [tuple(map(float, h)) for f in lib.glob('completionist_*.luau') for h in re.findall(r'^\{ "[^"]+", (-?[\d.]+), (-?[\d.]+), (-?[\d.]+)', f.read_text(encoding='utf-8'), re.M)]
ground = lambda x, y: min(heights, key=lambda h: math.hypot(h[0] - x, h[1] - y))[2]   # of the closest spot we know
several, without = [], []
def row(name):
    if name in PICK: return next(r for r in cars if r['id'] == PICK[name])
    want = words(ALIAS.get(name, name)); same = [r for r in cars if want <= words(r['name'])]
    if not same: without.append(name); return None
    same.sort(key=lambda r: (not r['id'].startswith('standout'), len(words(r['name']))))
    if any(math.dist(r['at'], same[0]['at']) > 40 for r in same): several.append((name, [(r['id'], r['name'], *map(round, r['at'])) for r in same]))
    return same[0]
have = {}
for i in (1, 2):
    for a, b in re.findall(r'^\["(k-[^"]+)"\] = "((?:[^"\\]|\\.)*)",', (OUT / f'completionist_cards{i}.luau').read_text(encoding='utf-8'), re.M): have[a] = b
places, cards = {}, {}
def card(sid, name):
    r = row(name)
    if r and not have.get(sid, '')[1:]:
        text = re.sub(r'^Set: [^;]*(; ?|$)', '', (r['description'] or '').translate(PLAIN)).strip()
        if text: cards[sid] = '+' + text
    return (*r['at'], ground(*r['at'])) if r else None
adds, keys, drop = {'standout': [], 'vehicle': [], 'animal': []}, {}, []
for l in (HERE / 'added_names.tsv').read_text(encoding='utf-8').splitlines():
    if not l or l[0] == '#': continue
    kind, sid, codes, name = l.split('\t'); codes = [int(c, 16) for c in codes.split()] if codes != '-' else []
    if kind == 'keys': keys[sid] = codes
    elif kind == 'drop': drop.append(sid)
    else: adds[kind].append((name, sid, card(sid, name) if kind == 'standout' else None, codes))
for m in re.finditer(r'^\{ "([^"]+)",(.*?)"((?:[^"\\]|\\.)*)"[^\n]*keys = ', part(lists, 'standout'), re.M):
    if m[1] in drop: continue
    p = card(m[1], m[3].replace('\\"', '"'))
    if p and not re.match(r' -?\d', m[2]): places[m[1]] = p
# the standouts without a code: by set. '?' = Open GTA 6 Map names no set, so it can be in any set that lacks places
in_set, sets = {}, {}
for name, sid, p, codes in adds['standout']:
    c = [m[1] for r in cars if words(ALIAS.get(name, name)) <= words(r['name']) for m in [re.match(r'Set: ([^;]*)', r['description'] or '')] if m]
    in_set[sid] = max(set(c), key=c.count) if c else '?'
known = {c for rows in adds.values() for *_, codes in rows for c in codes} | {c for k in keys.values() for c in k}
unknown = [sid for name, sid, p, codes in adds['standout'] if not codes and in_set[sid] == '?']
for l in (HERE / 'standout_sets.tsv').read_text(encoding='utf-8').splitlines():
    if l[0] == '#': continue
    s, codes = l.split('\t'); codes = [int(c, 16) for c in codes.split() if int(c, 16) not in known]
    mine = [sid for name, sid, p, k in adds['standout'] if not k and in_set[sid] == s]
    if len(codes) == 1 == len(mine): next(r for r in adds['standout'] if r[1] == mine[0])[3].append(codes[0])   # only one left
    elif codes: sets[s] = (codes, mine, [] if len(codes) <= len(mine) else unknown)
at3 = lambda p: ', '.join(f'{a:.1f}' for a in p); hx = lambda k: ', '.join(map(hex, k))
o = ['-- Made by tools/build_added.py: what CompletionistVI\'s lists lack. Places: Open GTA 6 Map, CC BY 4.0; heights: about.', 'return {', 'places = {']
o += [f'["{i}"] = {{ {at3(p)} }},' for i, p in sorted(places.items())] + ['},', 'keys = {'] + [f'["{i}"] = {{ {hx(k)} }},' for i, k in keys.items()] + ['},', 'drop = { ' + ', '.join(f'["{i}"] = true' for i in drop) + ' }, -- the game does not count these', 'spots = {']
o.insert(o.index('drop = { ' + ', '.join(f'["{i}"] = true' for i in drop) + ' }, -- the game does not count these'), 'sets = { -- codes, places in the set, places that may be in it')
at = o.index('sets = { -- codes, places in the set, places that may be in it') + 1; ids = lambda v: ', '.join(f'"{i}"' for i in v)
o[at:at] = [f'{{ codes = {{ {hx(c)} }}, spots = {{ {ids(m)} }}, maybe = {{ {ids(u)} }} }}, -- {s}' for s, (c, m, u) in sets.items()] + ['},']
print('sets', len(sets), 'codes', sum(len(v[0]) for v in sets.values()), 'places', sum(len(v[1]) for v in sets.values()), 'no set', len(unknown), {s: (len(v[0]), len(v[1])) for s, v in sets.items() if v[2]})
for kind, rows in adds.items():
    o += [f'{kind} = {{'] + [f'{{ "{i}", ' + (at3(p) + ', ' if p else '') + f'{q(n)}' + (f', keys = {{ {hx(k)} }}' if k else '') + ' },' for n, i, p, k in rows] + ['},']
(OUT / 'completionist_added.luau').write_text('\n'.join(o + ['},', '} :: any']) + '\n', encoding='utf-8', newline='\n')
(OUT / 'completionist_cards3.luau').write_text('-- Made by tools/build_added.py, as completionist_cards1. Texts: Open GTA 6 Map by fbritoferreira, CC BY 4.0.\nreturn {\n' + '\n'.join(f'["{i}"] = {q(t)},' for i, t in sorted(cards.items())) + '\n} :: { [string]: string }\n', encoding='utf-8', newline='\n')
print({k: len(v) for k, v in adds.items()}, 'places', len(places), 'texts', len(cards), '| not on the map:', without)
for s in several: print('several places:', *s)
