"""The hoops' places from your own copy of the game, for build_codes.py. Only reads.
usage: read_places.py <game folder> <VISE source folder, for tools/rpf9_meta_inspect.py> <places.json to write>
levels.rpf holds a zone file with the hoops: the place (x, y, z, x again) stands 192 bytes before the code it belongs to."""
import importlib.util, json, os, struct, sys, zlib
from pathlib import Path
def joaat(s):
    h = 0
    for c in s.lower().encode(): h = (h + c) & 0xffffffff; h = (h + (h << 10)) & 0xffffffff; h ^= h >> 6
    h = (h + (h << 3)) & 0xffffffff; h ^= h >> 11; return (h + (h << 15)) & 0xffffffff
game, vise, out = sys.argv[1:4]; path = Path(game) / 'levels.rpf'; size = os.path.getsize(path); STEP = 32 << 20
spec = importlib.util.spec_from_file_location('rpf', Path(vise) / 'tools/rpf9_meta_inspect.py'); rpf = importlib.util.module_from_spec(spec); spec.loader.exec_module(rpf)
want = {joaat(f'basketballhoop{n}') for n in range(100)}; found = {}
with open(path, 'rb') as f:
    for start in range(0, size, STEP):
        f.seek(start); d = f.read(STEP); heads = d[::4096]; i = heads.find(b'x')
        while i >= 0 and len(found) < len(want):
            p = i * 4096; i = heads.find(b'x', i + 1)
            try: psin = zlib.decompressobj().decompress(d[p:p + 4096], 16)[:4] == b'PSIN'
            except zlib.error: continue
            part = psin and rpf._reassemble(f, size, start + p)
            if not part or not (want & set(struct.unpack(f'<{len(part[0]) // 4}I', part[0][:len(part[0]) // 4 * 4]))): continue
            b = part[0]
            for q in range(192, len(b) - 3, 4):
                code, = struct.unpack_from('<I', b, q); x, y, z, again = struct.unpack_from('<4f', b, q - 192)
                if code in want and x == again and 1 < abs(x) < 12000 and abs(y) < 12000: found[code] = (round(x, 1), round(y, 1))
        if len(found) == len(want): break
Path(out).write_text(json.dumps([[c, *p] for c, p in sorted(found.items())]), encoding='utf-8'); print(len(found), 'of', len(want), 'hoops')
