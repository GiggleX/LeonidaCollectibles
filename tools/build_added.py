"""What CompletionistVI's lists lack: standout vehicles, a few vehicles and animals, and where nearly all standouts are.
usage: build_added.py <CompletionistVI/scripts/lib> <Open GTA 6 Map locations.json> [file for a table that says how each link was found]
What to add: tools/added_names.tsv. Most standouts there have no code: for those the mod gets the codes and places of their set
(tools/standout_sets.tsv, made by read_sets.py) and of their model (tools/standout_models.tsv, made by read_models.py). Where that
leaves one vehicle it gets the code; then the order of the game's list
(tools/standout_order.tsv) decides. What is still open stays together, and the mod ticks the closest one when the game counts one of them. Places, clues: Open GTA 6 Map (CC BY 4.0), found by name."""
import itertools, json, math, re, sys
from pathlib import Path
lib, rows_file = map(Path, sys.argv[1:3]); HERE = Path(__file__).resolve().parent; OUT = HERE.parent / 'scripts/lib'
A, B, C, D = 31.9646, -16372.07, -31.9862, 16378.67   # Open map x, y -> game x, y
lists = (lib / 'leonidacollectibles_lists.luau').read_text(encoding='utf-8')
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
heights = [tuple(map(float, h)) for f in lib.glob('leonidacollectibles_*.luau') for h in re.findall(r'^\{ "[^"]+", (-?[\d.]+), (-?[\d.]+), (-?[\d.]+)', f.read_text(encoding='utf-8'), re.M)]
heights = [h for h in heights if h[2] > 0]   # 0: not known. Below 0: in the water or under the ground
# Where the closest spot says nothing. The hangars of VCIA: the game itself put the player on the ground beside them, at -2470.2, -44.8, with the middle of the body at 4.5 (live test, 2026-12-30)
MEASURED = [(-2500, -80, 150, 3.5)]   # x, y, how far around, height of the ground
ground = lambda x, y: next((g for a, b, r, g in MEASURED if math.hypot(a - x, b - y) < r), None) or min(heights, key=lambda h: math.hypot(h[0] - x, h[1] - y))[2]   # of the closest spot we know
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
    for a, b in re.findall(r'(?m)^(k-\S+) (.*)$', (OUT / f'leonidacollectibles_cards{i}.luau').read_text(encoding='utf-8').replace('\\n', '\n')): have[a] = b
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
    if codes: sets[s] = (codes, mine)
# What each code can be: a vehicle of its set (or of no known set), and of its model where standout_models.tsv has it
model = dict((int(c, 16), n) for l in (HERE / 'standout_models.tsv').read_text(encoding='utf-8').splitlines() if l[0] != '#' for c, n in [l.split('\t')])
name_of = {sid: name for name, sid, *_ in adds['standout']}
def fits(code, sid):
    car = {w for w in words(model.get(code, '')) if not w.isdigit() and len(w) > 2} - {'classic', 'custom', 'drop'}
    return not car or bool(car & words(name_of[sid]))
can = {c: {i for i in mine + unknown if fits(c, i)} for codes, mine in sets.values() for c in codes}
code_of, why = {}, {}
# A named recipe with the same preset as the code (standout_named.tsv, made by read_presets.py), and a model whose name only one vehicle left for the code has
tsv = lambda f: [l.split('\t') for l in (HERE / f).read_text(encoding='utf-8').splitlines() if l[0] != '#']
base = {int(c, 16): m for c, m in tsv('standout_base.tsv')}
sure = {int(c, 16): (next(i for i, n in name_of.items() if n == name), 'named recipe', f'Save Garage has it by name, with the preset {p} of the code') for c, name, p in tsv('standout_named.tsv')}
for c, v in can.items():
    hit = [i for i in v if base.get(c) in words(name_of[i])]
    if c not in model and c not in sure and len(hit) == 1: model[c] = base[c]; sure[c] = (hit[0], 'model', 'the only vehicle of this model')
for c, (sid, rule, how) in sure.items():
    if c not in can: continue
    code_of[sid] = c; why[sid] = (rule, how, len(can[c])); del can[c]
    for v in can.values(): v.discard(sid)
def settle():
    """One step: a code with one vehicle left, a vehicle with one code left, or as many codes as vehicles among themselves."""
    for c, v in can.items():
        if len(v) == 1: return c, next(iter(v)), 'the only vehicle left for this code'
    for i in sorted({i for v in can.values() for i in v}):
        who = [c for c in can if i in can[c]]
        if len(who) == 1: return who[0], i, 'the only code left for this vehicle'
    for v in {frozenset(v) for v in can.values() if v}:
        if sum(bool(w) and w <= v for w in can.values()) == len(v):
            for c in can:
                if not can[c] <= v and can[c] & v: can[c] -= v; return settle()
# The game's own preset names say which vehicle these are (GTA-VI-Save-Library, GPL-3.0: "vehiclepreset_rebel_excon_hunting_preset1" and so on; each hashes to its code)
NAMED = {0xec0dafbb: 's-applesauce-bobcat', 0x0f51f064: 's-brets-rebel', 0x5cc52481: 's-class-act-comet', 0x3bc3e9f7: 's-emancipator-stallion', 0xac584927: 's-holdout-sungrazer', 0xa15322a7: 's-obsidian-sovereign'}
for c, sid in NAMED.items():
    code_of[sid] = c; why[sid] = ('named', "the game's own preset name", 1); can.pop(c, None)
    for v in can.values(): v.discard(sid)
while step := settle():
    code_of[step[1]] = step[0]; why[step[1]] = ('set and model', step[2], len(can[step[0]])); del can[step[0]]
    for v in can.values(): v.discard(step[1])
# The recipe of this name has a preset that the game's file keeps with another number than the code left over for it
DOUBT = {'s-emancipator-stallion'}
# Elimination alone is no proof: neither a set on the map nor a model speaks for it. That one is left fully by hand, not in a group of one
alone = [sid for sid, c in code_of.items() if c not in NAMED and c not in model and (sid in unknown or sid in DOUBT)]
for sid in alone: del code_of[sid]; why[sid] = ('open', 'by elimination alone: no set on the map, no model', '')
for name, sid, p, k in adds['standout']:
    if sid in code_of: k.append(code_of[sid])
# The game lists each set in the order of the names, with a few exceptions. An answer counts where it fits that order clearly better than any other
order = [[int(c, 16) for c in l.split('\t')[1].split()] for l in (HERE / 'standout_order.tsv').read_text(encoding='utf-8').splitlines() if l[0] != '#']
name_at = {int(k, 16): m[1] for m in re.finditer(r'^\{ "[^"]+",.*?"((?:[^"\\]|\\.)*)"[^\n]*keys = \{([^}]*)\}', part(lists, 'standout'), re.M) for k in re.findall('0x[0-9a-f]+', m[2])}
name_at |= {c: name for name, sid, p, k in adds['standout'] for c in k}
def chain(g):
    """The longest run of known names that is in order: the few that are out of place would only mislead."""
    best = []
    for o, c in enumerate(g):
        if c in name_at: best.append(max((b for b in best if b[-1][1] <= name_at[c].lower()), key=len, default=[]) + [(o, name_at[c].lower())])
    return max(best, key=len, default=[])
def off(names):
    """How many pairs are the wrong way round, with the known names and among these."""
    n = 0
    for g in order:
        known_names = chain(g)
        mine = [(o, names[c].lower()) for o, c in enumerate(g) if c in names]
        n += sum((o < i) != (a < b) for i, b in mine for o, a in known_names) + sum(a > b for (_, a), (_, b) in itertools.combinations(mine, 2))
    return n
def together():
    """Codes that share vehicles."""
    out = []
    for c, v in can.items():
        if v: near = [g for g in out if g[1] & v]; out = [g for g in out if not g[1] & v] + [([c] + [x for g in near for x in g[0]], set(v).union(*(g[1] for g in near)))]
    return out
def by_order():
    """One group settled, or None. Each one settled can help with the next."""
    for codes, ids in together():
        if len(codes) != len(ids) or any(c not in model for c in codes): continue   # without a model, the order would be all there is
        tries = sorted((off({c: name_of[i] for c, i in zip(codes, t)}), t) for t in itertools.permutations(sorted(ids)) if all(i in can[c] for c, i in zip(codes, t)))
        if len(tries) > 1 and tries[0][0] <= 1 and tries[1][0] - tries[0][0] >= 3:
            for i in ids: why[i] = ('order of the list', f'{len(ids)} vehicles together: {tries[0][0]} pairs out of order, the next best answer {tries[1][0]}', len(ids))
            return list(zip(codes, tries[0][1]))
while took := by_order():
    for c, i in took: next(r for r in adds['standout'] if r[1] == i)[3].append(c); name_at[c] = name_of[i]; del can[c]
    print('by the order:', ', '.join(name_of[i] for c, i in took))
groups = together()   # once all of a group's codes count, all of its vehicles are found
sets = {i: (sorted(cs), sorted(v), []) for i, (cs, v) in enumerate(sorted(groups, key=lambda g: sorted(g[1])))}
print('by elimination alone, so left by hand:', alone)
print('settled by set and model', len(code_of), 'open', sum(len(g[0]) for g in groups), 'no vehicle left for', [hex(c) for c, v in can.items() if not v])
at3 = lambda p: ', '.join(f'{a:.1f}' for a in p); hx = lambda k: ', '.join(map(hex, k))
o = ['-- Made by tools/build_added.py: what CompletionistVI\'s lists lack. Places: Open GTA 6 Map, CC BY 4.0; heights: about.', 'return {', 'places = {']
o += [f'["{i}"] = {{ {at3(p)} }},' for i, p in sorted(places.items())] + ['},', 'keys = {'] + [f'["{i}"] = {{ {hx(k)} }},' for i, k in keys.items()] + ['},', 'drop = { ' + ', '.join(f'["{i}"] = true' for i in drop) + ' }, -- the game does not count these', 'spots = {']
o.insert(o.index('drop = { ' + ', '.join(f'["{i}"] = true' for i in drop) + ' }, -- the game does not count these'), 'sets = { -- codes, places in the set, places that may be in it')
at = o.index('sets = { -- codes, places in the set, places that may be in it') + 1; ids = lambda v: ', '.join(f'"{i}"' for i in v)
o[at:at] = [f'{{ codes = {{ {hx(c)} }}, spots = {{ {ids(m)} }}, maybe = {{ {ids(u)} }} }}, -- {", ".join(sorted({model.get(x, "model not known") for x in c}))}' for s, (c, m, u) in sets.items()] + ['},']
print('sets', len(sets), 'codes', sum(len(v[0]) for v in sets.values()), 'places', sum(len(v[1]) for v in sets.values()), 'no set', len(unknown), {s: (len(v[0]), len(v[1])) for s, v in sets.items() if v[2]})
for kind, rows in adds.items():
    o += [f'{kind} = {{'] + [f'{{ "{i}", ' + (at3(p) + ', ' if p else '') + f'{q(n)}' + (f', keys = {{ {hx(k)} }}' if k else '') + ' },' for n, i, p, k in rows] + ['},']
(OUT / 'leonidacollectibles_added.luau').write_text('\n'.join(o + ['},', '} :: any']) + '\n', encoding='utf-8', newline='\n')
(OUT / 'leonidacollectibles_cards3.luau').write_text('-- Made by tools/build_added.py, as leonidacollectibles_cards1. Texts: Open GTA 6 Map by fbritoferreira, CC BY 4.0.\nreturn { text = "\\n' + ''.join(f'{i} {q(t)[1:-1]}\\n' for i, t in sorted(cards.items())) + '" } :: { [string]: string }\n', encoding='utf-8', newline='\n')
print({k: len(v) for k, v in adds.items()}, 'places', len(places), 'texts', len(cards), '| not on the map:', without)
for s in several: print('several places:', *s)
if len(sys.argv) > 3:
    set_name = {c: l.split('\t')[0] for l in (HERE / 'standout_order.tsv').read_text(encoding='utf-8').splitlines() if l[0] != '#' for c in [int(x, 16) for x in l.split('\t')[1].split()]}
    out = ['name\tcode\tset of the code (the game)\tset of the vehicle (Open GTA 6 Map)\tmodel of the code (the game)\trule\thow\tvehicles it could still be at that step']
    for name, sid, p, k in sorted(adds['standout']):
        w = why.get(sid, ('open', 'more than one answer fits', len(next((v for c, v in groups if sid in v), '')))); c = k[0] if k else None
        out.append('\t'.join([name, f'0x{c:08x}' if c else '-', set_name.get(c, '-') if c else '-', in_set[sid] if in_set[sid] != '?' else 'not named', model.get(c, 'not known') if c else '-', *map(str, w)]))
    Path(sys.argv[3]).write_text('\n'.join(out) + '\n', encoding='utf-8', newline='\n')
