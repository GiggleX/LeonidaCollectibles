"""Which of the game's own descriptions belongs to which vehicle, and the vehicle's category in the game.
usage: build_about.py <game folder> <Save Garage engine folder>. Only reads. Writes scripts/lib/leonidacollectibles_kinds.luau (categories) and
installer/texts.txt (the list's id and the key of its description). The texts themselves are not written anywhere: the installer takes them
out of the player's own game. A vehicle's description has the key of its name with "_desc" behind it."""
import ast, re, struct, sys, zlib
from pathlib import Path
MASK = 0xffffffff; root = Path(__file__).resolve().parent.parent; lib = root / 'scripts/lib'; engine = Path(sys.argv[2])
def table(path, marker):
    """{key: text} of the first text table in the file with the marker in it. Tables lie in packed blocks at every 16 bytes; a long one has more than one."""
    d = path.read_bytes(); i = d.find(b'\x78\xda')
    while i >= 0:
        if i % 16 == 0:
            try: head = zlib.decompressobj().decompress(d[i:i + 4096], 24)
            except zlib.error: head = b''
            if head[16:20] == b'0DRP':
                x, p = b'', i
                while True:
                    z = zlib.decompressobj()
                    try: b = z.decompress(d[p:p + (1 << 20)])
                    except zlib.error: break
                    x += b; p += (min(1 << 20, len(d) - p) - len(z.unused_data) + 15) // 16 * 16
                    if len(b) < 65536 or d[p:p + 2] != b'\x78\xda': break
                if marker in x: return read(x)
        i = d.find(b'\x78\xda', i + 2)
def read(x):
    at = {}
    q = x.index(struct.pack('<I', 0xa8478889))
    for n in range(4): size, where = struct.unpack_from('<II', x, q + 16 * n + 4); at[n] = (where & 0xfffffff, size)
    (places, plen), _, (keys, klen), (texts, _) = at.values(); out = {}
    for b in range(keys, keys + klen, 272):   # 17 rows of 16 bytes, the first is about the group
        for a in range(b + 16, b + 272, 16):
            k, _, v = struct.unpack_from('<IIQ', x, a)
            if v & 1 and 16 * (v >> 24) < plen:
                s = texts + (struct.unpack_from('<Q', x, places + 16 * (v >> 24) + 8)[0] >> 20); out[k] = x[s:x.index(b'\0', s)].decode('utf-8')
    return out
# The game's hash can be taken back to where its last letter went in, and carried on with more letters.
inv = lambda a: pow(a, -1, 1 << 32)
def back(h, n):
    r = h
    for _ in range(32 // n + 1): r = h ^ r >> n
    return r
def with_desc(k):
    h = back(k * inv(32769) & MASK, 11) * inv(9) & MASK
    for c in b'_desc': h = h + c & MASK; h = h + (h << 10) & MASK; h ^= h >> 6
    h = h + (h << 3) & MASK; h ^= h >> 11; return h + (h << 15) & MASK
T = table(Path(sys.argv[1]) / 'data.rpf', b'Robust commercial van')
cars = [(m[1].lower(), int(m[2], 16), int(m[3], 16), m[5]) for m in re.finditer(r"^    \('([^']+)', 0x([0-9a-f]+), 0x([0-9a-f]+), ('[^']*'|\"[^\"]*\"), '([^']*)'", (engine / 'garagedata.py').read_text(encoding='utf-8'), re.M)]
other = {v: k for k, v in ast.literal_eval(re.search(r'^GAME_NAMES = (\{.*?\})', (engine / 'vehicles_compendium.py').read_text(encoding='utf-8'), re.M | re.S)[1]).items()}   # the list's name for a model: the model
def joaat(s):
    h = 0
    for c in s.encode(): h = h + c & MASK; h = h + (h << 10) & MASK; h ^= h >> 6
    h = h + (h << 3) & MASK; h ^= h >> 11; return h + (h << 15) & MASK
by = {}
for c in cars: by[c[1]] = by[c[2]] = c
model = {c[0]: c for c in cars}
for name, m in other.items(): by[joaat(name)] = model[m]
KINDS = ['Coupes', 'Muscle Cars', 'Off-Road Vehicles', 'Pickups', 'Sedans', 'Sports Cars', 'Supercars', 'SUVs', 'Vans', 'Bikes', 'Watercraft', 'Aircraft', 'Trucks',
    'Utility Vehicles', 'Emergency Vehicles', 'Military Vehicles', 'Industrial Vehicles', 'Transport Vehicles', 'Other']
FULL = {'Sports': 'Sports Cars', 'Utility': 'Utility Vehicles', 'Emergency': 'Emergency Vehicles', 'Military': 'Military Vehicles', 'Industrial': 'Industrial Vehicles', 'Other land vehicles': 'Other'}
named = {}
for k, s in T.items(): named.setdefault(s.replace("Wyman '64", "'64"), set()).add(k)
part = (lib / 'leonidacollectibles_lists.luau').read_text(encoding='utf-8').split('id = "vehicle"')[1].split('\n{ id = ')[0]
about, kinds, none, seen = [], [], [], {}
for m in re.finditer(r'^\{ "([^"]+)",.*?"((?:[^"\\]|\\.)*)"[^\n]*keys = \{([^}]*)\}', part, re.M):
    hit = {by[int(k, 16)] for k in re.findall('0x[0-9a-f]+', m[3]) if int(k, 16) in by}; assert len(hit) == 1, (m[2], hit); c = hit.pop()
    kind = FULL.get(c[3], c[3]); kinds.append((m[1], KINDS.index(kind) + 1)); seen[kind] = seen.get(kind, 0) + 1
    d = {k for k in [with_desc(c[2])] if k in T} or {k for k in map(with_desc, named.get(m[2], ())) if k in T}
    if len(d) == 1: about.append((m[1], d.pop()))
    else: none.append(m[2])
# Not in the lists of CompletionistVI, from the page of each in the game's own list of discoveries
kinds += [('m-rentalbus', 18), ('m-0x865b7f60', 18), ('m-transgressor', 2), ('m-swamp', 3), ('m-216cstreamer', 12), ('m-furrowtc2350', 17)]
(lib / 'leonidacollectibles_kinds.luau').write_text('\n'.join(['--!nonstrict', "-- The game's own category of each vehicle. Made by tools/build_about.py.", 'local kinds = {}', 'kinds.names = { ' + ', '.join(f'"{k}"' for k in KINDS) + ' }', 'kinds.of = {'] + [f'["{i}"] = {k},' for i, k in kinds] + ['}', 'return kinds', '']), encoding='utf-8', newline='\n')
(root / 'installer/texts.txt').write_text(''.join(f'{i} {k:08x}\n' for i, k in about), encoding='utf-8', newline='\n')
print(len(kinds), 'vehicles,', len(about), 'with a description; none:', ', '.join(none)); print(seen)
