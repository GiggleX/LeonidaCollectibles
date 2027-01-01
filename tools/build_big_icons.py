"""Makes scripts/lib/leonidacollectibles_big_<name>.png: each menu icon once more, 96 pixels wide, for where the menu draws it large on a large screen.
In leonidacollectibles_art.png an icon has 44 pixels. The shapes are the same: the map's drawing where a list has one, else the one in that picture,
made larger with smooth edges. Run it after build_menu_icons.py. usage: build_big_icons.py"""
import math, re, struct, zlib
from pathlib import Path
lib = Path(__file__).resolve().parent.parent / 'scripts/lib'
AB = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+-'
WIDE, HIGH, SIZE = 54, 50, 96
SMALL = {'c00', 'c10', 'c01', 'c11', 'ps_cross', 'ps_triangle', 'press', 'back', 'forth', 'left', 'right', 'check', 'fold', 'unfold', 'sort', 'map_off'}   # never drawn large

def read(png):   # the opacity of each pixel
    data, at, parts = png.read_bytes(), 8, b''
    while at < len(data):
        n, tag = struct.unpack('>I4s', data[at:at + 8]); body = data[at + 8:at + 8 + n]; at += 12 + n
        if tag == b'IHDR': w, h, depth, kind, _, _, lace = struct.unpack('>IIBBBBB', body)
        if tag == b'IDAT': parts += body
    assert depth == 8 and lace == 0 and kind in (4, 6)
    size = {4: 2, 6: 4}[kind]; raw, rows, before = zlib.decompress(parts), [], bytearray(w * size)
    for y in range(h):
        line = raw[y * (w * size + 1):(y + 1) * (w * size + 1)]; f, row = line[0], bytearray(line[1:])
        for i in range(len(row)):
            a, b, c = row[i - size] if i >= size else 0, before[i], before[i - size] if i >= size else 0
            p = a + b - c; near = min((abs(p - a), 0, a), (abs(p - b), 1, b), (abs(p - c), 2, c))[2]
            row[i] = (row[i] + (0, a, b, (a + b) // 2, near)[f]) & 255
        rows.append(row); before = row
    return [row[size - 1::size] for row in rows]

def bend(t):   # Mitchell and Netravali's curve: smooth, and an edge stays where it is
    t = abs(t)
    return (7 * t ** 3 - 12 * t ** 2 + 16 / 3) / 6 if t < 1 else (-7 / 3 * t ** 3 + 12 * t ** 2 - 20 * t + 32 / 3) / 6 if t < 2 else 0.0
def larger(rows, w, h):   # rows of 0 to 1 -> w x h
    def one(line, n):
        out, step = [], len(line) / n
        for i in range(n):
            at = (i + 0.5) * step - 0.5; a = math.floor(at) - 1
            out.append(sum(line[j] * bend(at - j) for j in range(a, a + 4) if 0 <= j < len(line)))
        return out
    wide = [one(r, w) for r in rows]
    return list(zip(*[one(c, h) for c in zip(*wide)]))
chunk = lambda tag, d: struct.pack('>I', len(d)) + tag + d + struct.pack('>I', zlib.crc32(tag + d))

art = (lib / 'leonidacollectibles_art.luau').read_text(encoding='utf-8')
cell, cols = (int(v) for v in re.search(r'cell = (\d+), cols = (\d+)', art).groups()); sheet = read(lib / 'leonidacollectibles_art.png')
shapes = {m[1]: m[2][:WIDE * HIGH // 3] for m in re.finditer(r'^    (\w+) = "([^"]+)"', (lib / 'leonidacollectibles_icons.luau').read_text(encoding='utf-8'), re.M)}
for old in lib.glob('leonidacollectibles_big_*.png'): old.unlink()
total = done = 0
for n, name in enumerate(re.findall(r'^    "(\w+)",', art, re.M)):
    if name in SMALL: continue
    if name in shapes:
        ink = [(AB.index(c) >> s & 3) / 3 for c in shapes[name] for s in (4, 2, 0)]; rows = [ink[y * WIDE:(y + 1) * WIDE] for y in range(HIGH)]
    else:
        x, y = n % cols * cell + 1, n // cols * cell + 1; rows = [[v / 255 for v in r[x:x + cell - 2]] for r in sheet[y:y + cell - 2]]
    grow = SIZE / len(rows[0]); high = round(len(rows) * grow); top = (SIZE - high) // 2
    big = [[0] * SIZE for _ in range(SIZE)]
    for y, r in enumerate(larger(rows, SIZE, high)):
        big[top + y] = [round(max(0.0, min(1.0, (v - 0.5) * grow + 0.5)) * 255) for v in r]   # an edge is one pixel wide again
    raw = b''.join(b'\0' + b''.join(b'\xff' + bytes([a]) for a in r) for r in big)
    png = b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', SIZE, SIZE, 8, 4, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b'')
    (lib / f'leonidacollectibles_big_{name}.png').write_bytes(png); done += 1; total += len(png)
print(done, 'icons,', total, 'bytes')
