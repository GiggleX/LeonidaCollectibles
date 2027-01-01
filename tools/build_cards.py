"""Makes the texts of the hover cards and the picture list, for every CompletionistVI list.
usage: build_cards.py <CompletionistVI/scripts/lib> <Open GTA 6 Map locations.json> <picture list out> [folder with the JPEGs]
Also makes the places of the weapon variants (leonidacollectibles_places.luau), found by name.
With the JPEG folder, only pictures that exist there are named. Places, texts: Open GTA 6 Map (CC BY 4.0)."""
import json, math, re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent)); from better_english import better
lib, rows_file, todo = map(Path, sys.argv[1:4])
have = {p.stem for p in Path(sys.argv[4]).glob('*.jpg')} if len(sys.argv) > 4 else None
OUT = Path(__file__).resolve().parent.parent / 'scripts/lib'
A, B, C, D = 31.9646, -16372.07, -31.9862, 16378.67   # Open map x, y -> game x, y
# list -> Open map category, how far apart (m) the two may put it. Knife flights, tags, drug labs: nothing sure enough.
KIND = dict(card=('card', 25), flamingo=('flamingo', 25), hoop=('hoop', 25), doubloon=('doubloon', 25), ocio=('doubloon', 25),
    meteorite=('meteorite', 25), stickup=('store', 25), smash=('smash', 25), bank=('bank', 25), payday=('payday', 25), gang=('gang', 25),
    bookswap=('bookswap', 25), towatm=('towatm', 25), art=('streetart', 25), style=('magazine', 25), waink=('waink', 25), mural=('mural', 25),
    underwater=('underwater', 25), kitty=('kittylab', 25), jump=('stunt', 25), base=('basejump', 25), bridge=('bridge', 25), sit=('meditation', 25),
    race=('race', 25), trial=('race', 25), range=('range', 25), drone=('drone', 25), pool=('arcade', 12), golf=('arcade', 25), arcade=('arcade', 12),
    gym=('leisure', 25), playlist=('playlist', 25), book=('magazine', 25), watch=('watch', 25), egg=('easteregg', 12), safe=('safe', 12),
    safeb=('safe', 12), scoop=('scoop', 25), garage=('safehouse', 25), standout=('vehicle', 25), wyman=('other', 25), dive=('treasure', 25))
SPOT = re.compile(r'^\{ "([^"]+)", (-?[\d.]+), (-?[\d.]+), (-?[\d.]+)(.*)\},?$')
STR = r'"((?:[^"\\]|\\.)*)"'
rows = json.loads(rows_file.read_text(encoding='utf-8'))
for r in rows: r['gx'], r['gy'] = A * r['x'] + B, C * r['y'] + D
lists = {}
for f in ('data', 'extra', 'activities', 'more', 'lists'):
    cur = None
    for line in (lib / f'leonidacollectibles_{f}.luau').read_text(encoding='utf-8').splitlines():
        h = re.match(r'\s*\{ id = "(\w+)"', line)
        if h: cur = h[1]
        m = SPOT.match(line.strip())
        if m:
            g = re.search(rf'\bnote = {STR}', m[5]); n = re.match(rf', {STR}', m[5])
            lists.setdefault(cur, []).append(dict(id=m[1], x=float(m[2]), y=float(m[3]), name=n[1] if n else '', note=g[1] if g else ''))
words = lambda t: re.sub(r'[^a-z0-9]+', ' ', t.lower()).strip()
pairs = []
for lid, spots in lists.items():
    kind, near = KIND.get(lid, (None, 0))
    for i, s in enumerate(spots):
        for j, r in enumerate(rows):
            if r['kind'] == kind and abs(r['gx'] - s['x']) < near and abs(r['gy'] - s['y']) < near:
                d = math.hypot(r['gx'] - s['x'], r['gy'] - s['y'])
                # another card can lie close by: the name has to agree
                if d < near and (lid != 'card' or words(s['name'].split(' (')[0]) in words(r['name'] or '')): pairs.append((d, lid, i, j))
used = set()
for d, lid, i, j in sorted(pairs):   # each row belongs to one spot, the closest pair first
    s = lists[lid][i]
    if 'row' not in s and j not in used: s['row'], s['d'] = rows[j], d; used.add(j)
# Weapon variants: CompletionistVI only has their names and codes.
ALIAS = {'Swamp Bait Akulus': 'Gold Revolver', 'Buntosaurus Bat': 'Bat Batesaurio', 'Scrapper VF5C': 'Scraper VF5C', "Russo's 1922": "President Russo's Pistol", 'Smuggler Gorse 425': 'Legendary Shotgun', 'Unpacked Comshot 12': 'Comshot 12', 'Iron & Oak WCR1': 'Iron & Oak WCR-1',
    'Black Eagle Import M306 TMR': 'M306 TMR Rifle (Black Eagle Import)', "Hunter's Laird 350": 'Laird 350 Longarm Rifle (Hunters event reward)', 'Money Bag 1922': 'Money Bag & Deadringer 1922 Pistols'}
part = (lib / 'leonidacollectibles_lists.luau').read_text(encoding='utf-8').split('id = "variant"')[1].split('\n{ id = ')[0]
guns, places, lost, several = [r for r in rows if r['kind'] == 'weapon'], [], [], []
heights = [(float(a), float(b), float(c)) for f in lib.glob('leonidacollectibles_*.luau') for a, b, c in re.findall(r'^\{ "[^"]+", (-?[\d.]+), (-?[\d.]+), (-?[\d.]+)', f.read_text(encoding='utf-8'), re.M)]
# Where Open GTA 6 Map has a weapon at several places: the row to take.
PICK = {'Gun Nut SMS-01': 'unique-weapon-069', 'CPD Moreland 850': 'unique-weapon-097', 'Quarter Mile ES9': 'unique-weapon-003', 'Swamp Bait Akulus': 'weapon-spawn-025'}   # the house in the Keys, the exit of the cells, the gang operation, the cabin southwest of Hamlet (the pin with its own name is 5.7 km off; this one has the same text)
for sid, name in re.findall(r'^\{ "([^"]+)", "((?:[^"\\]|\\.)*)"', part, re.M):
    want = set(words(ALIAS.get(name, name)).split())
    same = [r for r in guns if want <= set(words(r['name']).split())]
    if name in PICK: same = [r for r in same if r['id'] == PICK[name]]
    elif len(same) > 1 and max(math.hypot(r['gx'] - same[0]['gx'], r['gy'] - same[0]['gy']) for r in same) > 40: several.append((name, [(r['id'], r['name'], round(r['gx']), round(r['gy'])) for r in same]))
    if not same: lost.append(name); lists.setdefault('variant', []).append(dict(id=sid, x=0, y=0, name=name, note='')); continue
    row = min(same, key=lambda r: len(words(r['name']))); x, y = row['gx'], row['gy']
    z = min(heights, key=lambda h: math.hypot(h[0] - x, h[1] - y))[2]   # the ground of the closest spot we know
    places.append(f'["{sid}"] = {{ {x:.1f}, {y:.1f}, {z:.1f} }},')
    lists.setdefault('variant', []).append(dict(id=sid, x=x, y=y, name=name, note='', row=row, d=0))
(OUT / 'leonidacollectibles_places.luau').write_text('-- Made by tools/build_cards.py: where the weapon variants are. x, y: Open GTA 6 Map (CC BY 4.0); z: about.\nreturn { {\n' + '\n'.join(places) + '\n} :: { [string]: { number } } }\n', encoding='utf-8', newline='\n')
print(len(places), 'variants with a place, without:', lost)
for n, r in several: print('several places:', n, r)
lua = lambda s: '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', ' ').replace('\r', '') + '"'
# The map font of the overlay: plain characters only.
PLAIN = str.maketrans({'\u2018': "'", '\u2019': "'", '\u201c': '"', '\u201d': '"', '\u2013': '-', '\u2014': '-', '\u2026': '...', '\u00a0': ' ', '\u2192': '>'})
DULL = re.compile(r'^(a |an )?[\w\' -]{0,24}\.?$')
# The menu keeps codes hidden until asked: sentences that only give one go, and numbers in the others are masked.
def no_codes(t):
    if not re.search(r'\b(code|codes|pin|combination|combo|password)\b', t, re.I): return t
    part = r'(?:\b\d+(?:-\d+){2,}\b|(?<![\d$,.#])\b\d{4,}\b)'
    keep = [x for x in re.split(r'(?<=[.!?])\s+|;\s*', t) if not re.fullmatch(rf"(?:(?:the|a|an|one|two|three|four|five|members?|reports?|safe|garage|barn|door|vault|code|codes|combination|combo|password|computer|is|are|of|or|and|in)\b|{part}|[\s:,.()'~-])+", x, re.I) or not re.search(part, x)]
    t = re.sub(part, '****', ' '.join(keep))
    return re.sub(r'(password:?\s*)[A-Z]{4,}\b', r'\1****', t).strip()
# Mixed up in the source: the game's own description of these four places says it the other way round
SWAP = {'r-03aa7058': (('Robbery: Teller', 'Robbery: Vault'), ('$15,000 - $45,000', '$95,000 - $140,000')),   # and which of the two banks has the vault
    'r-1dcac6d7': (('Robbery: Vault', 'Robbery: Teller'), ('$95,000 - $140,000', '$15,000 - $45,000'))}
GAME = {'r-03aa7058': ('Small bank with', 'Large bank with'),
    'r-1dcac6d7': ('Large bank with', 'Small bank with'),
    'r-16ac21b3': ('Large, low-end jewelry store with a range of merchandise.', 'Large, high-end jewelry store with luxury pieces for wealthy clientele.'),
    'r-827f773c': ('Large, high-end jewelry store with luxury pieces for wealthy clientele.', 'Large, low-end jewelry store with a range of merchandise.')}
cards, pics, seen = [], [], set()
for lid, spots in lists.items():
    n = p = t = 0
    for s in spots:
        r = s.get('row') or {}
        clue = (r.get('description') or '').translate(PLAIN).strip()
        clue = no_codes(clue)
        if DULL.match(clue) or words(clue) in (words(s['name']), words(s['note'])): clue = ''
        clue = better(clue)
        if s['id'] in GAME: a, b = GAME[s['id']]; assert a in clue; clue = clue.replace(a, b)
        for a, b in SWAP.get(s['id'], ()): assert a in clue; clue = clue.replace(a, b)
        pic = re.sub(r'[^A-Za-z0-9-]', '_', s['id']) if r.get('screenshot') else None
        if pic: pics.append((r['screenshot'], pic))
        if pic and have is not None and pic not in have: pic = None
        n += bool(r); p += bool(pic); t += bool(clue)
        if (pic or clue) and s['id'] not in seen:
            seen.add(s['id']); cards.append(f'{s["id"]} {lua(("+" if pic else "-") + clue)[1:-1]}\\n')
    ds = sorted(s['d'] for s in spots if 'd' in s)
    print(f'{lid:10} {len(spots):4} spots {n:4} matched {p:4} pictures {t:4} texts' + (f'  median {ds[len(ds)//2]:.1f} m' if ds else ''))
half = (len(cards) + 1) // 2
for k, part in enumerate((cards[:half], cards[half:]), 1):
    f = OUT / f'leonidacollectibles_cards{k}.luau'
    f.write_text('-- Made by tools/build_cards.py. One text, a line for each spot: its id, "+" with a picture or "-" without, then the clue. Small ones take twice the memory.\n-- Texts: Open GTA 6 Map by fbritoferreira, CC BY 4.0, shortened and reworded in places.\nreturn { text = "\\n' + ''.join(part) + '" } :: { [string]: string }\n', encoding='utf-8', newline='\n')
    print(f.name, f.stat().st_size, 'bytes')
dedupe = {}
for a, b in pics: dedupe.setdefault(b, a)
todo.write_text(''.join(f'{a} {b}\n' for b, a in dedupe.items()), encoding='utf-8', newline='\n')
print(len(cards), 'cards,', len(dedupe), 'pictures to have')
