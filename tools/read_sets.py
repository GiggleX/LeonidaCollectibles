"""The standout vehicles' sets as the game lists them, for the ones CompletionistVI has no code for: tools/standout_sets.tsv. Only reads.
usage: read_sets.py <game folder> <VISE source folder, for tools/rpf9_meta_inspect.py> <CompletionistVI/scripts/lib> <Open GTA 6 Map locations.json>
One metadata file in pack/story000/story000.rpf has a list of codes for each set. A list gets its name from the vehicles in it that
CompletionistVI knows and Open GTA 6 Map (CC BY 4.0) puts in a set. Which code is which vehicle is not said there, but most of each list is in the order
of the names: that order goes to tools/standout_order.tsv."""
import collections, importlib.util, json, os, re, struct, sys, zlib
from pathlib import Path
game, vise, lib, rows_file = map(Path, sys.argv[1:5]); HERE = Path(__file__).resolve().parent; path = game / 'pack/story000/story000.rpf'; size = os.path.getsize(path); STEP = 32 << 20
spec = importlib.util.spec_from_file_location('rpf', vise / 'tools/rpf9_meta_inspect.py'); rpf = importlib.util.module_from_spec(spec); spec.loader.exec_module(rpf)
part = (lib / 'leonidacollectibles_lists.luau').read_text(encoding='utf-8').split('id = "standout"')[1].split('\n{ id = ')[0]
base = {int(k, 16): m[1].replace('\\"', '"') for m in re.finditer(r'^\{ "[^"]+",.*?"((?:[^"\\]|\\.)*)"[^\n]*keys = \{([^}]*)\}', part, re.M) for k in re.findall('0x[0-9a-f]+', m[2])}
PLAIN = str.maketrans({'\u2018': "'", '\u2019': "'", '\u201c': '"', '\u201d': '"'})
words = lambda s: set(re.sub(r"[^a-z0-9 ]", ' ', s.translate(PLAIN).lower().replace("'", '')).split())
cars = [(words(r['name']), m[1]) for r in json.loads(rows_file.read_text(encoding='utf-8')) if r['kind'] == 'vehicle' and 'tandout' in r['type'] for m in [re.match(r'Set: ([^;]*)', r['description'] or '')] if m]
alias = {p[0]: p[2] for l in (HERE / 'standout_rows.tsv').read_text(encoding='utf-8').splitlines() for p in [l.split('\t')] if l[:1] != '#' and len(p) > 2 and p[1] == 'name'}
def set_of(name):
    c = collections.Counter(s for w, s in cars if words(alias.get(name, name)) <= w)
    return c.most_common(1)[0][0] if c else None
def lists(b):
    """The lists of codes in one file: a pointer (12 bits section, the rest the byte in it) and the length twice."""
    o, secs = 16, [struct.unpack_from('<II', b, 8)]
    while b[o:o + 8] == b'\xaa' * 8:
        h = struct.unpack_from('<II', b, o + 8); o += 16
        if h[0] == 0x70707070: break
        secs.append(h)
    at = []
    for h, n in secs: at.append((o, n)); o = (o + n + 15) // 16 * 16
    for q in range(0, len(b) - 16, 4):
        p, hi, c = struct.unpack_from('<3I', b, q); k, i, off = c & 0xffff, p & 0xfffff, p >> 20 | hi << 12
        if k == c >> 16 and 0 < k < 100 and 0 < i <= len(at) and hi < 1 << 12 and off + 4 * k <= at[i - 1][1] and at[i - 1][0] + off + 4 * k <= len(b): yield struct.unpack_from(f'<{k}I', b, at[i - 1][0] + off)
best = (0, b'')
with open(path, 'rb') as f:
    for start in range(0, size, STEP):
        f.seek(start); d = f.read(STEP); heads = d[::4096]; i = heads.find(b'x')
        while i >= 0:
            p = i * 4096; i = heads.find(b'x', i + 1)
            try: psin = zlib.decompressobj().decompress(d[p:p + 4096], 16)[:4] == b'PSIN'
            except zlib.error: continue
            blob = psin and rpf._reassemble(f, size, start + p)
            if not blob or len(blob[0]) > 1 << 19: continue
            b = blob[0]; n = len(set(base) & set(struct.unpack(f'<{len(b) // 4}I', b[:len(b) // 4 * 4])))
            if n > best[0]: best = (n, b)
out, order = {}, {}
for g in lists(best[1]):
    mine = [x for x in g if x in base]
    if mine:
        name = collections.Counter(s for x in mine for s in [set_of(base[x])] if s).most_common(1)
        rest = [x for x in g if x not in base]
        if rest: out[name[0][0]] = rest; order[name[0][0]] = g
(HERE / 'standout_sets.tsv').write_text('# Made by read_sets.py: the set, and the codes in it that no free list names\n' + ''.join(f'{s}\t{" ".join(f"0x{x:08x}" for x in sorted(g))}\n' for s, g in sorted(out.items())), encoding='utf-8', newline='\n')
(HERE / 'standout_order.tsv').write_text('# Made by read_sets.py: the set, and all of its codes in the order the game lists them\n' + ''.join(f'{s}\t{" ".join(f"0x{x:08x}" for x in g)}\n' for s, g in sorted(order.items())), encoding='utf-8', newline='\n')
print(best[0], 'known codes in the file,', len(out), 'sets,', sum(map(len, out.values())), 'codes without a name')
