"""Which vehicle each standout code belongs to: tools/standout_models.tsv, for the codes in standout_sets.tsv. Only reads the game.
usage: read_models.py <game folder> <CompletionistVI/scripts/lib>
packs.rpf has a file for each vehicle model, with the codes of its versions in it. The model's own code is in there too, and
CompletionistVI's vehicle list has the name for that one."""
import re, struct, sys, zlib
from pathlib import Path
game, lib = map(Path, sys.argv[1:3]); HERE = Path(__file__).resolve().parent; path = game / 'packs.rpf'; STEP = 32 << 20; BLOCK = 1 << 18
part = (lib / 'leonidacollectibles_lists.luau').read_text(encoding='utf-8').split('id = "vehicle"')[1].split('\n{ id = ')[0]
cars = {int(k, 16): m[1].replace('\\"', '"') for m in re.finditer(r'^\{ "[^"]+",.*?"((?:[^"\\]|\\.)*)"[^\n]*keys = \{([^}]*)\}', part, re.M) for k in re.findall('0x[0-9a-f]+', m[2])}
want = {int(c, 16) for l in (HERE / 'standout_sets.tsv').read_text(encoding='utf-8').splitlines() if l[:1] != '#' for c in l.split('\t')[1].split()}
found, cur = {}, set()
def close():
    mine = [cars[c] for c in cur if c in cars]
    if len(mine) == 1:
        for c in cur & want: found.setdefault(c, set()).add(mine[0])
with open(path, 'rb') as f:
    size = path.stat().st_size; at = 0
    while at < size:
        f.seek(at); d = f.read(STEP + BLOCK); q = 0
        while q < min(STEP, len(d)):
            if d[q] == 0x78 and d[q + 1:q + 2] in (b'\x01', b'\x5e', b'\x9c', b'\xda'):
                z = zlib.decompressobj()
                try: x = z.decompress(d[q:q + BLOCK])
                except zlib.error: x = b''
                if x and z.eof:
                    if x[16:20] == b'0DRP': close(); cur = set()   # a new file; what follows without this belongs to it
                    cur |= set(struct.unpack(f'<{len(x) // 4}I', x[:len(x) // 4 * 4])) & (want | set(cars))
                    q = (q + min(BLOCK, len(d) - q) - len(z.unused_data) + 15) // 16 * 16; continue
            q += 16
        at += q
close()
rows = {c: next(iter(v)) for c, v in found.items() if len(v) == 1}
(HERE / 'standout_models.tsv').write_text('# Made by read_models.py: the code, and the vehicle whose file it is in\n' + ''.join(f'0x{c:08x}\t{n}\n' for c, n in sorted(rows.items())), encoding='utf-8', newline='\n')
print(len(want), 'codes,', len(rows), 'with a vehicle, in two files:', {hex(c): v for c, v in found.items() if len(v) > 1})
