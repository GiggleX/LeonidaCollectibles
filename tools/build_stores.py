"""Makes leonidacollectibles_stores.luau and leonidacollectibles_stores_names.luau: every piece of clothing of the unmodded game, and
which store sells which. usage: build_stores.py <folder with the read data> <Save Garage engine folder>
The folder has stores.json (what the game's lists say), storefiles.json (which store uses which list, and where it is),
racks.json (the racks of each store), hidden.json (what UNLOCK_IS_VISIBLE says no to) and pl.json (names of places). Names of the clothes: Save Garage (GPL-3.0)."""
import collections, json, re, sys, zlib
from pathlib import Path
data, engine = Path(sys.argv[1]), sys.argv[2]
sys.dont_write_bytecode = True; sys.path.insert(0, engine)
import garmentfamilies as F, garmentnames as G, gamewardrobeitems as W
LIB = Path(__file__).resolve().parent.parent / 'scripts/lib'
load = lambda n: json.load(open(data / n, encoding='utf-8'))
raw = load('stores.json'); R, SRC = raw['rules'], raw['src']
racks = {o: set(k) for o, p, _, k in load('racks.json')}
KINDS = [('Tops', 'clothes', 'tshirt tanktop shirt sweatshirt hoodie basetops bodice'), ('Jackets', 'clothes', 'jacket gilet coat'),
    ('Pants, Shorts and Skirts', 'clothes', 'pants shorts skirt basebottoms'), ('Dresses and One-Pieces', 'clothes', 'dress shirtdress fullbody costume'),
    ('Swimwear and Underwear', 'clothes', 'bra undies swimsuit lingerie socks tape'), ('Shoes', 'shoes', 'shoes boots'),
    ('Hats and Helmets', 'clothes', 'hat helmet'), ('Masks and Bandanas', 'clothes', 'masks wrap bandana'), ('Glasses', 'stalls', 'shades specs goggles'),
    ('Jewelry and Watches', 'watch', 'watch bracelet necklace rings piercing anklets'), ('Other', 'clothes', '')]
NOT_CLOTHES = re.compile('hair|beard|toenails|fingernails|medicaldressing')
def typ(i): return str(F.FAMILIES[F.VARIANTS[i][0]][2] or '')
def kind(i):
    t, best = typ(i), (0, len(KINDS) - 1)
    for k, (_, _, words) in enumerate(KINDS):
        for w in words.split():
            if t.startswith(w) and len(w) > best[0]: best = (len(w), k)
    return best[1]
piece = lambda i: i in F.VARIANTS and i in W.GAME_ITEMS and not NOT_CLOTHES.match(typ(i))
who = lambda i: F.VARIANTS[i][0][0]
label = lambda i: (G.LABELS.get(i) or [None])[0] or 'Unnamed piece'
# --- the stores
GUN, SHOE = ('gun-stores', 'shooting-ranges'), ('Callus', 'Podiumsports', 'Wehaveshoes', 'Flip Flop House')
NICE = {'Thisthat': 'This / That', 'Podiumsports': 'Podium Sports', 'Wehaveshoes': 'WHS', 'Alphasports': 'Alpha Sports', 'Alines Thrift': "Aline's Thrift Store",
    'Billes Keylentogift': "Billie's Key Lento Gift Shop", 'Littlecubasouvenir': 'Little Cuba Souvenir Store', 'Lostmines Souvenirstore': 'Lost Mines Souvenirs',
    'Niftythreads': 'Nifty Threads Island Wear', 'Washedsouvenirs': 'Washed Ashore Souvenirs', 'Wonderwhale': 'The Wonder Whale', "De'Luge Swimwear": "De'luge Swimwear",
    'Islanddreams Boatcharter': 'Island Dreams Boat Charter', 'Ammunation Chuckstackle': "Ammu-Nation, Chuck's Tackle", 'Ironandoak': 'Iron and Oak', 'Rustywillis Hunting': 'Rusty Willis Hunting'}
AT = {(-2264, -5561): 'Second-Hand Stall, Key Lento', (-6522, 2958): 'Second-Hand Stall, Port Gellhorn', (-398, 1686): 'Vice Vinyl', (-3093, -6614): 'Souvenir Stand, Southern Keys',
    (-4775, 4440): 'Thrillbilly Mud Club', (-6406, 2777): 'Race Fan Stand, Port Gellhorn', (-2257, -5260): 'The Rusty Anchor', (-6368, 3890): 'WHS', (-280, 3736): 'Frontier Golf',
    (-3881, 706): 'King Gator Adventure Golf', (-280, 49): 'Beach Stand', (-322, 3958): 'Mall Stand, Waning Sands', (-6859, 297): 'Mall Stand, Capri', (277, 514): 'Beach Stand, Waxman Island',
    (1417, 1761): 'Ajax Gym'}
places = [p for p in load('pl.json') if p[3] not in ('atms', 'arcade', 'pool', 'hoops')]
def near(x, y, a): return ((a[0] - x) ** 2 + (a[1] - y) ** 2) ** .5
stores = []
for s in load('storefiles.json'):
    x, y, z = s['pos']; got = dict(s['got']); have = racks.get(s['at'], set())
    if 'E' in got: continue                                        # hair salons
    main = [h for a, h in s['got'] if a in 'CD']; p = min(places, key=lambda q: near(x, y, q))
    if p[3] in ('hair', 'tattoos') and near(x, y, p) < 40: continue
    sets = {'L': [], 'J': []}
    for a, h in s['got']:
        rows = [i for i, n in R[h]['IN'] if piece(i)]
        if a in 'AB' and '8f63c2e2' not in have: continue            # the sunglasses stand is not in this one
        for w in 'LJ':
            part = [i for i in rows if who(i) == w]
            if part: sets[w].append(frozenset(part))
    for key, w in (('SRC-39C5D33F-A', 'J'), ('SRC-9D28EA9C-A', 'L')):  # neck gaiters, bandanas, body armor
        out = {i for a, h in s['got'] for i, _ in R[h].get('OUT', [])}
        for node in sorted({n for _, n in SRC[key]} & have):
            part = [i for i, n in SRC[key] if n == node and piece(i) and who(i) == w and i not in out]
            if part: sets[w].append(frozenset(part))
    if not sets['L'] and not sets['J']: continue
    hand = [n for (a, b), n in AT.items() if near(x, y, (a, b)) < 9]; name = hand[0] if hand else p[4] if near(x, y, p) < 30 else 'Shop'
    name = name.split(' - ')[0] if p[3] == 'clothes' else name; name = NICE.get(name, name)
    cat = 'shoes' if p[4] in SHOE and not hand or name == 'WHS' else 'guns' if p[3] in GUN and not hand else 'clothes' if main and p[3] == 'clothes' and not hand else 'stalls'
    same = [t for t in stores if near(x, y, t['pos']) < 12 and t['name'] == name]
    if same:
        for w in 'LJ': same[0]['sets'][w] += [q for q in sets[w] if q not in same[0]['sets'][w]]
        same[0]['main'] |= bool(main)
    else: stores.append(dict(pos=(x, y, z), name=name, cat=cat, sets=sets, main=bool(main)))
# lists of ours that could not be read: which stores have them (their count is not whole)
GAPS = {'Stock 305': ('J', '010d09fa'), "De'luge Swimwear": ('L', '0059fb7f')}
for s in stores:
    g = GAPS.get(s['name']); s['gap'] = ''
    if g and g[1] in R: s['sets'][g[0]].append(frozenset(i for i, _ in R[g[1]]['IN'] if piece(i)))
    elif g: s['gap'] = g[0]
    for w in 'LJ':                                                   # no piece twice
        a = s['sets'][w]
        if sum(map(len, a)) != len(frozenset().union(*a)): s['sets'][w] = [frozenset().union(*a)]
sold = {i for s in stores for w in 'LJ' for q in s['sets'][w] for i in q}
# --- every piece, in groups; what no store sells comes last
own = set(raw['own'])
rest = {i for i in F.VARIANTS if i not in sold and piece(i) and ((G.LABELS.get(i) or [0] * 5)[4] == 'game' or i in own)}
rest -= {i for i in rest if 'costume' in label(i).lower() and i not in own}
natural = lambda s: [int(t) if t.isdigit() else t.lower() for t in re.split(r'(\d+)', s)]
order = lambda a: sorted(a, key=lambda i: (natural(label(i)), i))
groups = [(w, k, order(i for i in sold if who(i) == w and kind(i) == k)) for w in 'LJ' for k in range(len(KINDS))] + [(w, -1, order(i for i in rest if who(i) == w)) for w in 'LJ']
groups = [g for g in groups if g[2]]; index = {}
for _, _, items in groups:
    for i in items: index[i] = len(index)
AB = [chr(c) for c in range(35, 127) if c != 92]; assert len(AB) == 91 and len(index) < 91 * 91
code = lambda q: ''.join(AB[n // 91] + AB[n % 91] for n in sorted(index[i] for i in q))
q = lambda s: '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'
rules, number = [], {}
def rule(a):
    if a not in number: rules.append(a); number[a] = len(rules)
    return number[a]
count = collections.Counter(s['name'] for s in stores); seen = collections.Counter(); lines = []
AREAS = [n for n in load('areas.json')] if (data / 'areas.json').exists() else []
for s in sorted(stores, key=lambda s: (s['cat'], natural(s['name']), s['pos'])):
    seen[s['name']] += 1; name = s['name'] + (' %d' % seen[s['name']] if count[s['name']] > 1 else '')
    # the main list first: its missing pieces are named first
    r = {w: [rule(a) for a in sorted(s['sets'][w], key=lambda a: (-len(a), min(index[i] for i in a)))] for w in 'LJ'}
    lines.append('        { %s, "%s", %.0f, %.0f, %.0f, { %s }, { %s }%s },' % (q(name), s['cat'], *s['pos'], ', '.join(map(str, r['L'])), ', '.join(map(str, r['J'])), ', "%s"' % s['gap'] if s['gap'] else ''))
out = ['-- Every piece of clothing of the unmodded game and the stores that sell it: made by tools/build_stores.py from the game\'s own lists.',
    '-- groups: who, name, icon, how many. Their codes are in leonidacollectibles_stores_codes. rules: what a list sells, two letters a piece.', '-- stores: name, kind, x, y, z, the lists for Lucia, the lists for Jason, and whose list is not known yet.', '-- mark: changes with the order of the pieces. hidden: what the game did not offer when it was asked.', 'return {',
    '    mark = "%08x",' % zlib.crc32(''.join(i for _, _, items in groups for i in items).encode()), '    hidden = "%s",' % ''.join(i for i in load('hidden.json') if i in index), '    groups = {']
for w, k, items in groups: out.append('        { "%s", %s, "%s", %d },' % (w, q('Not Sold in Stores' if k < 0 else KINDS[k][0]), 'egg' if k < 0 else KINDS[k][1], len(items)))
out += ['    },', '    rules = {']
codes = ["-- The game's codes of the clothes in leonidacollectibles_stores: 8 hex digits a piece, a line for each group. Made by tools/build_stores.py.", '-- Only the small script reads it (leonidacollectibles_texts, kind "code").', 'return {'] + ['    "%s",' % ''.join(items) for _, _, items in groups] + ['}', '']
(LIB / 'leonidacollectibles_stores_codes.luau').write_text('\n'.join(codes), encoding='utf-8', newline='\n')
out += ['        "%s%s",' % (who(next(iter(a))), code(a).replace('"', '\\"')) for a in rules] + ['    },', '    stores = {'] + lines + ['    },', '}', '']
(LIB / 'leonidacollectibles_stores.luau').write_text('\n'.join(out), encoding='utf-8', newline='\n')
names = ['-- The names of the clothes, in the order of leonidacollectibles_stores: made by tools/build_stores.py. From Save Garage by NotHGM (GPL-3.0), which has them from the game.', 'return {']
names += ['    %s,' % q('\n'.join(label(i).replace('\n', ' ') for i in items)) for _, _, items in groups] + ['}', '']
(LIB / 'leonidacollectibles_stores_names.luau').write_text('\n'.join(names), encoding='utf-8', newline='\n')
print(len(index), 'pieces:', {w: sum(len(g[2]) for g in groups if g[0] == w and g[1] >= 0) for w in 'LJ'}, 'sold,', {w: sum(len(g[2]) for g in groups if g[0] == w and g[1] < 0) for w in 'LJ'}, 'not sold;', len(rules), 'lists;', collections.Counter(s['cat'] for s in stores))
print([(g[0], KINDS[g[1]][0] if g[1] >= 0 else '-', len(g[2])) for g in groups]); print('owned by', collections.Counter(who(i) for i in own if i in index), 'known', len(own & set(index)), 'of', len(own))

