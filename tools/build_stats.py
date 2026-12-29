"""Writes scripts/lib/leonidacollectibles_stats.luau: the numbers of the game's own vehicle cards (Progress > Vehicles, "Base Model Stats").
usage: build_stats.py <game folder> <Save Garage engine folder>. Only reads. The numbers are in common.rpf, in plain text (CVehicleBaseRatingsAndEstimatesMap);
Save Garage's garagedata.py says which model an entry of the list is. The game cuts them to one decimal: Thrax 879.5 is 8.7 on its card.
Standouts are not in there: the game works theirs out from their parts. They get the numbers of the model they are built on, where
tools/standout_base.tsv is certain about it; the menu says that these are the base model's."""
import ast, re, sys, zlib
import xml.etree.ElementTree as E
from pathlib import Path
d = (Path(sys.argv[1]) / 'common.rpf').read_bytes(); lib = Path(__file__).resolve().parent.parent / 'scripts/lib'
i, x = 0, b''
while not x.rstrip().endswith(b'</CVehicleBaseRatingsAndEstimatesMap>'):
    assert i < len(d), 'the table is not in there'
    if d[i] == 0x78 and d[i + 1] in (1, 0x5e, 0x9c, 0xda):
        z = zlib.decompressobj()
        try: b = z.decompress(d[i:i + (1 << 20)])
        except zlib.error: b = b''
        if b and z.eof and (x or b'<CVehicleBaseRatingsAndEstimatesMap>' in b[:200]): x += b; i += (min(1 << 20, len(d) - i) - len(z.unused_data) + 15) // 16 * 16; continue
    i += 16
P = ('ratingsRoad/fSpeedRating', 'ratingsRoad/fAccelerationRating', 'ratingsRoad/fHandlingRating', 'ratingsOffroad/fHandlingRating', 'fStrengthRating', 'ratingsOffroad/fOverallRating', 'ratingsRoad/fOverallRating')
base = {t.get('key').lower(): [float(t.find(p).get('value')) for p in P] for t in E.fromstring(x).find('Map').findall('Item')}
models = {}
for m in re.finditer(r"^    \('([^']+)', 0x([0-9a-f]+), 0x([0-9a-f]+), ('[^']*'|\"[^\"]*\"), '([^']*)'", (Path(sys.argv[2]) / 'garagedata.py').read_text(encoding='utf-8'), re.M):
    models[int(m[3], 16)] = models[int(m[2], 16)] = (m[1].lower(), m[4][1:-1], m[5])
def joaat(s):
    h = 0
    for c in s.encode(): h = h + c & 0xffffffff; h = h + (h << 10) & 0xffffffff; h ^= h >> 6
    h = h + (h << 3) & 0xffffffff; h ^= h >> 11; return h + (h << 15) & 0xffffffff
for m, name in ast.literal_eval(re.search(r'^GAME_NAMES = (\{.*?\})', (Path(sys.argv[2]) / 'vehicles_compendium.py').read_text(encoding='utf-8'), re.M | re.S)[1]).items():   # listed under another name than the model's
    models.setdefault(joaat(name), next(v for v in models.values() if v[0] == m))
part = (lib / 'leonidacollectibles_lists.luau').read_text(encoding='utf-8').split('id = "vehicle"')[1].split('\n{ id = ')[0]
rows, none = {}, []
def odd(v, group): return v[6] < 50 or max(v[:4]) > 1000 or min(v[2:4]) < 20 or re.search('boat|water|air|plane|heli', group, re.I)   # boats and aircraft have no real numbers
def shown(v): return [int(n / 10) for n in v[:4]] + [int(v[4] * 100 + 1e-4)] + [int(n) for n in v[5:]]
for m in re.finditer(r'^\{ "([^"]+)",.*?"((?:[^"\\]|\\.)*)"[^\n]*keys = \{([^}]*)\}', part, re.M):
    hit = {models[k] for k in (int(k, 16) for k in re.findall('0x[0-9a-f]+', m[3])) if k in models and models[k][0] in base}
    v = base[next(iter(hit))[0]] if len(hit) == 1 else None
    if v is None or odd(v, next(iter(hit))[2]): none.append((m[2], len(hit))); continue
    rows[m[1]] = shown(v)
standouts = (lib / 'leonidacollectibles_lists.luau').read_text(encoding='utf-8').split('id = "standout"')[1].split('\n{ id = ')[0]
of = {int(c, 16): k for c, k in (l.split('\t') for l in (Path(__file__).resolve().parent / 'standout_base.tsv').read_text(encoding='utf-8').splitlines() if l[:1] != '#')}
kind = {k: g for k, _, g in models.values()}; plain, left = len(rows), []
for m in re.finditer(r'^\{ "([^"]+)",.*?"((?:[^"\\]|\\.)*)"[^\n]*keys = \{([^}]*)\}', standouts, re.M):
    hit = {of.get(int(k, 16)) for k in re.findall('0x[0-9a-f]+', m[3])}; k = next(iter(hit)) if len(hit) == 1 else None
    if k not in base or k not in kind or odd(base[k], kind[k]): left.append(m[2]); continue
    rows[m[1]] = shown(base[k])
out = ['--!nonstrict', "-- The game's own numbers of each vehicle: speed, acceleration, asphalt handling, off-road handling, strength (of 100), then its off-road and street rating.",
    '-- Made by tools/build_stats.py from the game (build 1.0.2.1). Standouts (k-) have the numbers of the model they are built on.', '-- Vehicles with the same numbers share one row: less memory.', 'local r = {']
same = list(dict.fromkeys(tuple(v) for v in rows.values())); out += [f'    {{ {", ".join(map(str, v))} }},' for v in same] + ['}', 'return {']
out += [f'    ["{k}"] = r[{same.index(tuple(v)) + 1}],' for k, v in rows.items()] + ['}']
(lib / 'leonidacollectibles_stats.luau').write_text('\n'.join(out) + '\n', encoding='utf-8', newline='\n')
print(len(rows) - plain, 'of', len(rows) - plain + len(left), 'standouts; without:', left); print(len(base), 'models,', plain, 'of', plain + len(none), 'vehicles with numbers; without:', none)
