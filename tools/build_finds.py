"""Makes scripts/lib/leonidacollectibles_finds.luau, _finds2.luau, _finds3.luau, _services.luau and _hints.luau from the tables in tools/finds.
Run tools/bake_entries.py after it. usage: python -X utf8 tools/build_finds.py [folder with the full tables]
With a folder: first copies the rows and columns that the mod uses from there into tools/finds, and says what it left out."""
import collections, csv, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent; HERE = ROOT / 'tools/finds'; LIB = ROOT / 'scripts/lib'

def read(folder, name): return list(csv.DictReader((folder / f'{name}.tsv').open(encoding='utf-8', newline=''), delimiter='\t'))
def not_an_egg(r): return r['group'] == 'Not Identified Yet'
OWN = ['easter-eggs-2', 'scenery', 'decoration', 'shops-2']   # tables kept here by hand: no full table is copied over them
KEEP = {   # table: which rows the mod has, and why the others are left out; its columns
    'map-regions': (lambda r: None, 'id group name x y z note tracking source license'),
    'equipment': (lambda r: None, 'id name item_id source license'),
    'cheats': (lambda r: None, 'id group name what_it_does how_to_unlock source license'),
    'golf': (lambda r: None, 'id name x y z note source'),
    'hunting-areas': (lambda r: None, 'id name x y z note source'),
    'unique-clothing': (lambda r: None, 'id group name x y z item_code note source'),
    'yellow-loot-boxes': (lambda r: r['interior'] and 'in an interior', 'id x y z note note_quality source'),
    'hidden-packages': (lambda r: r['present'] != 'always' and 'only there in some states of an interior', 'id kind x y z interior note note_quality source'),
    'parachutes-and-body-armor': (lambda r: r['present'] != 'always' and 'only there in some states of an interior', 'id kind x y z interior source'),
    'events': (lambda r: None, 'id group name note hours show_as source license'),
    'event-spots': (lambda r: None, 'event x y z'),
    'easter-eggs': (lambda r: not_an_egg(r) and 'in easter-eggs-2', 'id group name x y z places note hours code_match source license'),
    'easter-egg-spots': (lambda r: None, 'entry x y z'),
    'shops': (lambda r: 'on the Clothing page already' if r['group'] == 'Clothing' or r['kind'] == 'Gun store' else not r['x'] and 'in shops-2', 'id group kind name x y z code source'),
    'missing-hints': (lambda r: r['check'] and 'the source pin is far from the entry', 'list id hint source license'),
}
def take(folder):
    HERE.mkdir(exist_ok=True); eggs = set()
    for name, (why, columns) in KEEP.items():
        rows, out, n = read(folder, name), [], collections.Counter()
        for r in rows:
            no = why(r)
            if no: n[no] += 1
            else: out.append(r)
        if name == 'easter-eggs': eggs = {r['id'] for r in out}
        if name == 'easter-egg-spots': out = [r for r in out if r['entry'] in eggs]
        columns = [c for c in columns.split() if c in rows[0]]
        with (HERE / f'{name}.tsv').open('w', encoding='utf-8', newline='') as f:
            w = csv.DictWriter(f, columns, delimiter='\t', lineterminator='\n', extrasaction='ignore'); w.writeheader(); w.writerows(out)
        print(f'{name}: {len(out)} of {len(rows)}', *(f'; {k}: {v}' for k, v in n.items()))

# Notes ----------------------------------------------------------------------------------------
FIX = {'Auf dem Dach.': 'On the roof.', "Climb the ladder in the pay n' spraw ally.": "Climb the ladder in the Pay 'n' Spray alley.", 'On the roof of the chang thaï & sushi.': 'On the roof of the Chang Thai & Sushi.',
    'Climb the ladder to the roof on the side of the “MONTOYA JEWELERS”, cross over to the next buildings roof and you’ll find the yellow loot box atop a fold out table.':
        "Climb the ladder on the side of Montoya Jewelers and cross over to the next building's roof: it is on a folding table.",
    'Located at a small, secluded campsite in the wooded interior of the island, northeast of the large inland lagoon. The yellow loot box is on the ground beside a camping tent and folding chair. Obtained the Thunder Lee collectible card (Vice City Flamingos) from this box, but its contents are definitely randomized.':
        'At a small campsite in the woods of the island, north-east of the large lagoon: on the ground beside a tent and a folding chair.',
    'Use the stairs on the backside of the building to reach the roof, then find the ladder that takes you to the top of the building. Yellow lootbox is to the right of the ladder behind an electrical box.':
        'Take the stairs at the back of the building to the roof, then the ladder to the top: right of the ladder, behind an electrical box.',
    'Yellow loot box, not the same as within the round building. Under the roofed right side, underneath the red boat, next to a couple of shelves and barrels.':
        'Not the one in the round building: under the roof on the right side, below the red boat, next to shelves and barrels.'}
NOTHING = {'Card.', 'Contained adrenaline.', 'Contained cash.', 'Contents are random.', 'Random loot or nothing.', 'Random loot.', 'Vice City Flamingos card.', 'Yellow loot box containing drugs.', 'La Perle.', 'Station.'}
def note_of(r, field='note'):
    s = re.sub(r'\s+', ' ', r[field]).strip().replace(' = ', ': ')
    s = FIX.get(s, s)
    return '' if s in NOTHING or r.get('note_quality') in ('missing', 'none') else s

# Luau -----------------------------------------------------------------------------------------
q = lambda s: '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
def num(v):
    v = round(float(v), 1); return str(int(v)) if v == int(v) else str(v)
def entry(sid, name, at=None, note='', group=None, key=None, marks=None, areas=None):
    out = [q(sid)] + ([num(v) for v in at] if at else []) + [q(name)]
    if note: out.append(f'note = {q(note)}')
    if group: out.append(f'set = {q(group)}')
    if key: out.append(f'key = {key}')
    if marks: out.append('marks = { { ' + ', '.join(marks) + ' } }')
    if areas: out.append('areas = { ' + ', '.join(areas) + ' }')
    return '    { ' + ', '.join(out) + ' },\n'
def lists(file, about, some):
    out = f'-- {about} Made by tools/build_finds.py from the tables in tools/finds; where they are from is in CREDITS.md.\nreturn {{\n'
    for (cid, name, one, flags), rows in some:
        ids = [r.split('"')[1] for r in rows]; assert len(ids) == len(set(ids)), cid
        out += f'{{ id = "{cid}", name = {q(name)}, one = {q(one)},{flags} spots = {{\n' + ''.join(rows) + '} },\n'
        print(f'{cid}: {len(rows)}')
    text = out + '}\n'; assert len(text.encode()) < 220 * 1024, (file, len(text.encode()))
    (LIB / f'leonidacollectibles_{file}.luau').write_text(text, encoding='utf-8', newline='\n')
here = lambda r: (r['x'], r['y'], r['z'] or 0) if r['x'] else None   # height 0: not known
def joaat(s):
    h = 0
    for b in s.lower().encode(): h = (h + b) & 0xffffffff; h = (h + (h << 10)) & 0xffffffff; h ^= h >> 6
    h = (h + (h << 3)) & 0xffffffff; h ^= h >> 11
    return (h + (h << 15)) & 0xffffffff
STORY = f'0x{joaat("story000"):08x}'
def short(kind, sid):   # "package-9bd69dd938f05d0d-2" -> "hp-9bd69dd9-2": kept in saves, so never to be changed
    _, code, *no = sid.split('-'); return '-'.join([kind, code[:8], *no])
INSIDE = 'Inside a building.'
PACKAGE = {'drugs, bagged': 'Drugs', 'drugs, other': 'Drugs', 'mailbox': 'Mailbox', 'cigar box': 'Cigar Box', 'cash box': 'Cash Box', 'hidden compartment': 'Hidden Compartment', 'cash, bagged or bundled': 'Cash',
           'cash, loose': 'Cash', 'jewellery bag': 'Jewelry Bag', 'lock-up chest': 'Lock-Up Chest', 'bag or case': 'Bag or Case'}
KIND = {'Bar': 'Bars', 'Counter restaurant': 'Counter Restaurants', 'Deli or cafe': 'Delis & Cafes', 'Fast food': 'Fast Food', 'Food truck': 'Food Trucks', 'Ice cream': 'Ice Cream', 'Kiosk': 'Kiosks & Stands',
        'Hair salon': 'Hair Salons', 'Tattoo parlor': 'Tattoo Parlors', 'Gym': 'Gyms', 'Nightclub': 'Nightclubs', 'Shooting range': 'Shooting Ranges', 'Strip club': 'Strip Clubs', 'ATM': 'ATMs', 'Bank': 'Banks',
        'Payday loans': 'Payday Loans', 'Convenience store': 'Convenience Stores', 'Electronics store': 'Electronics Stores', 'Jewelry store': 'Jewelry Stores', 'Liquor store': 'Liquor Stores', 'Other': 'Other Stores',
        'Pawn shop': 'Pawn Shops', 'Pawn shop with guns': 'Pawn Shops With Guns', 'Souvenir store': 'Souvenir Stores', 'Car rental': 'Car Rentals', 'Car wash': 'Car Washes', 'Charge point': 'Charge Points',
        'Gas station': 'Gas Stations', 'Mod shop': 'Mod Shops', "Pay 'n' Spray": "Pay 'n' Spray", 'Repair shop': 'Repair Shops', 'Salvage yard': 'Salvage Yards', 'Police impound': 'Police Impounds', 'Clothing stand': 'Clothing Stands', 'Yard sale': 'Yard Sales'}
SAID = {   # how sure it is what an easter egg or a piece of scenery is
    'confirmed': ('', ''), 'likely': ("This is most likely correct. If it isn't, please report it.", "This is most likely correct. If it isn't, please report it."),
    'unknown': ("We don't know yet what it is: only the game files list this location.", "We aren't sure what this is. Most likely it is only scenery.")}
DECOR = {'scoop': ('SCOOP Container', 'SCOOP Containers'), 'safe': ('Safe', 'Safes'), 'arcade': ('Arcade Machine', 'Arcade Machines'), 'atm': ('ATM', 'ATMs')}
UNSURE_NAME = "The name comes from the game files. If it doesn't fit, please report it."
ANYWHERE = 'It can happen in other places too: these are examples.'

def build():
    T = {n: read(HERE, n) for n in [*KEEP, *OWN]}
    T['shops'] += T['shops-2']
    spots = collections.defaultdict(list)
    for s in T['event-spots']: spots[s['event']].append(s)
    eggs = []
    more = collections.defaultdict(list)
    for s in T['easter-egg-spots']: more[s['entry']].append(s)
    for r in T['easter-eggs']:
        note = ' '.join(x for x in ((r['hours'] + '.') if r['hours'] else '', note_of(r), UNSURE_NAME if r['code_match'].startswith('name read') else '') if x)
        places = more[r['id']] or [r]
        assert places[0]['x'], r['id']
        for n, s in enumerate(places, 1):
            eggs.append(entry(r['id'] + (f'-{n}' if n > 1 else ''), r['name'] + (f' {n}' if len(places) > 1 else ''), here(s), note))
    for r in T['easter-eggs-2']:
        eggs.append(entry(r['id'], r['name'], here(r), ' '.join(x for x in ((r['hours'] + '.') if r['hours'] else '', r['note'], SAID[r['match']][0]) if x)))
    scenery = [entry(r['id'], r['name'], here(r), ' '.join(x for x in (r['note'], SAID[r['match']][1]) if x), 'Not Identified Yet' if r['match'] == 'unknown' else 'Identified') for r in T['scenery']]
    decor = [entry(r['id'], DECOR[r['kind']][0], here(r), ' '.join(x for x in (
        'Likely only decoration' + (', though the game files assign loot to it.' if r['loot'] else '.'), 'The game files assign no loot to it.' if r['kind'] == 'scoop' and not r['loot'] else '',
        'Inside a building, and only there in some versions of the room.' if r['present'] else INSIDE if r['interior'] else '') if x), DECOR[r['kind']][1]) for r in T['decoration']]
    events = []
    for r in T['events']:
        some = spots[r['id']]; assert some, r['id']
        note = ' '.join(x for x in ((r['hours'] + '.') if r['hours'] else '', note_of(r), ANYWHERE if 'examples' in r['show_as'] else '') if x)
        events.append(entry(r['id'].replace('event-', 'ev-'), r['name'], None, note, r['group'], areas=[str(round(float(s[a] or 0))) if a != 'r' else '1' for s in some for a in ('x', 'y', 'z', 'r')]))
    code = lambda r, tag: re.search(tag + r' (0x[0-9a-f]{8})', r['tracking'])[1]
    lists('finds', 'What 1.5 added, apart from the shops, the loot boxes and the packages.', [
        (('region', 'Map Regions', 'Region', ''), [entry(r['id'], r['name'], here(r), note_of(r), marks=('0x0f4a0603', code(r, 'qualifier'), STORY, '1')) for r in T['map-regions']]),
        (('equipment', 'Equipment', 'Equipment', ''), [entry(r['id'], r['name'], marks=('0xe3d3278c', r['item_id'], STORY, '1')) for r in T['equipment']]),
        (('cheat', 'Cheats', 'Cheat', ''), [entry(r['id'], r['name'], None, f"{r['what_it_does']} To unlock it: {r['how_to_unlock'][0].lower()}{r['how_to_unlock'][1:]}", r['group']) for r in T['cheats']]),
        (('golfcourse', 'Golf Courses', 'Golf course', ' more = true,'), [entry(r['id'], r['name'], here(r)) for r in T['golf']]),
        (('armor', 'Parachutes & Body Armor', 'Pickup', ' more = true,'), [entry(short('pu', r['id']), r['kind'].title(), here(r), INSIDE if r['interior'] else '', 'Parachutes' if r['kind'] == 'parachute' else 'Body Armor') for r in T['parachutes-and-body-armor']]),
        (('hunting', 'Hunting Areas', 'Hunting area', ' more = true,'), [entry(r['id'], r['name'], here(r)) for r in T['hunting-areas']]),
        (('unique', 'Unique Clothing', 'Clothing', ''), [entry(r['id'], r['name'], here(r), '' if r['x'] else 'The game puts it into containers. Where is not known yet.', key=r['item_code']) for r in T['unique-clothing']]),
        (('event', 'Random Events', 'Event', ' more = true, areas = true,'), events),
        (('egg', 'Secrets & Easter Eggs', 'Secret', ' more = true,'), eggs)])
    lists('finds2', 'Yellow loot boxes and packages.', [
        (('lootbox', 'Yellow Loot Boxes', 'Yellow loot box', ' more = true, quiet = true,'), [entry(short('lb', r['id']), 'Yellow Loot Box', here(r), note_of(r)) for r in T['yellow-loot-boxes']]),
        (('package', 'Hidden Packages', 'Package', ' more = true, quiet = true,'), [entry(short('hp', r['id']), PACKAGE[r['kind']], here(r), note_of(r) or (INSIDE if r['interior'] else ''), PACKAGE[r['kind']]) for r in T['hidden-packages']])])
    lists('finds3', 'Scenery and decoration.', [
        (('scenery', 'Scenery', 'Object', ' more = true,'), scenery),
        (('decor', 'Likely Decoration', 'Object', ' more = true, quiet = true,'), decor)])
    of = lambda *groups: [entry(r['id'].replace('shop-', 'sh-'), r['name'], here(r), r.get('note', ''), KIND[r['kind']]) for r in T['shops'] if r['group'] in groups]
    shop = ' more = true, quiet = true,'
    loans = [e for e, r in zip(of('Money'), [r for r in T['shops'] if r['group'] == 'Money']) if r['kind'] == 'Payday loans']; assert len(loans) == 7   # nothing shows that they hand out money
    lists('services', 'Shops and services.', [
        (('salon', 'Hair Salons & Tattoo Parlors', 'Salon', shop), of('Hair Salons & Tattoo Parlors')), (('food', 'Food & Drink', 'Restaurant or bar', shop), of('Food & Drink')),
        (('store', 'Stores', 'Store', shop), of('Stores', 'Weapons') + loans), (('fuel', 'Vehicle Services', 'Vehicle service', shop), of('Vehicles')),
        (('money', 'Banks & ATMs', 'Bank or ATM', shop), [e for e in of('Money') if e not in loans]), (('leisure', 'Leisure', 'Leisure', shop), of('Leisure'))])
    rows = [(r['id'], note_of(r, 'hint')) for r in T['missing-hints']]; rows = [r for r in rows if r[1]]
    (LIB / 'leonidacollectibles_hints.luau').write_text('-- Notes for entries that had none, from Open GTA 6 Map (CC BY 4.0). Made by tools/build_finds.py; tools/bake_entries.py puts them into the entries.\nreturn {\n'
        + ''.join(f'    [{q(a)}] = {q(b)},\n' for a, b in rows) + '}\n', encoding='utf-8', newline='\n')
    print('hints:', len(rows))
if __name__ == '__main__':
    if sys.argv[1:]: take(Path(sys.argv[1]))
    build()
