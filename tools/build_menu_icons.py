"""Puts the drawings of the map icons (leonidacollectibles_icons.luau) into the menu's picture, leonidacollectibles_art.png: the lists look the same in both.
The other icons in it stay as they are. Run it after build_map_icons.py. usage: build_menu_icons.py"""
import re, struct, zlib
from pathlib import Path
lib = Path(__file__).resolve().parent.parent / 'scripts/lib'
AB = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+-'
WIDE, HIGH = 54, 50   # the drawing in the file of the map icons, two bits a pixel
art = (lib / 'leonidacollectibles_art.luau').read_text(encoding='utf-8')
w, h, cell, cols = (int(v) for v in re.search(r'w = (\d+), h = (\d+), cell = (\d+), cols = (\d+)', art).groups())
names = re.findall(r'^    "(\w+)",', art, re.M)
png = lib / 'leonidacollectibles_art.png'
data, at, parts, kind = png.read_bytes(), 8, b'', None
while at < len(data):
    n, tag = struct.unpack('>I4s', data[at:at + 8])
    if tag == b'IHDR': pw, ph, depth, kind, _, _, lace = struct.unpack('>IIBBBBB', data[at + 8:at + 8 + n])
    if tag == b'IDAT': parts += data[at + 8:at + 8 + n]
    at += 12 + n
assert (pw, ph, depth, lace) == (w, h, 8, 0) and kind in (4, 6), (pw, ph, depth, kind, lace)
size = {4: 2, 6: 4}[kind]
raw, rows, before = zlib.decompress(parts), [], bytearray(w * size)
for y in range(h):
    line = raw[y * (w * size + 1):(y + 1) * (w * size + 1)]; f, row = line[0], bytearray(line[1:])
    for i in range(len(row)):
        a, b, c = row[i - size] if i >= size else 0, before[i], before[i - size] if i >= size else 0
        p = a + b - c; near = min((abs(p - a), 0, a), (abs(p - b), 1, b), (abs(p - c), 2, c))[2]
        row[i] = (row[i] + (0, a, b, (a + b) // 2, near)[f]) & 255
    rows.append(row); before = row
alpha = [bytearray(row[size - 1::size]) for row in rows]
new = [n for n in re.findall(r'^    (\w+) = "', (lib / 'leonidacollectibles_icons.luau').read_text(encoding='utf-8'), re.M) if n not in names and n != 'found']
if new:   # icons the sheet doesn't have yet go to its end
    names += new; high = -(-len(names) // cols) * cell + 2; alpha += [bytearray(w) for _ in range(high - h)]
    art = art.replace(f'h = {h},', f'h = {max(h, high)},').replace('\n} }', ''.join(f'\n    "{n}",' for n in new) + '\n} }'); h = max(h, high)
    (lib / 'leonidacollectibles_art.luau').write_text(art, encoding='utf-8', newline='\n')
shapes = {m[1]: m[2][:WIDE * HIGH // 3] for m in re.finditer(r'^    (\w+) = "([^"]+)"', (lib / 'leonidacollectibles_icons.luau').read_text(encoding='utf-8'), re.M)}
room, done = cell - 2, 0
for n, name in enumerate(names):
    if name not in shapes: continue
    ink = [AB.index(c) >> s & 3 for c in shapes[name] for s in (4, 2, 0)]
    x0, y0, step, top = n % cols * cell + 1, n // cols * cell + 1, WIDE / room, (room - HIGH * room / WIDE) / 2
    part = lambda a, b, i: max(0.0, min(b, i + 1) - max(a, i))   # how much of pixel i lies between a and b
    for y in range(room):
        t = (y - top) * step
        for x in range(room):
            l = x * step
            v = sum(ink[j * WIDE + i] * part(l, l + step, i) * part(t, t + step, j) for j in range(max(0, int(t)), min(HIGH, int(t + step) + 1)) for i in range(int(l), min(WIDE, int(l + step) + 1)))
            alpha[y0 + y][x0 + x] = round(v / 3 / step / step * 255)
    done += 1
missing = sorted(set(shapes) - set(names) - {'found'}); assert not missing, missing
chunk = lambda tag, d: struct.pack('>I', len(d)) + tag + d + struct.pack('>I', zlib.crc32(tag + d))
out = b''.join(b'\0' + b''.join(b'\xff' * (size - 1) + bytes([a]) for a in row) for row in alpha)
png.write_bytes(data[:8] + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, kind, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(out, 9)) + chunk(b'IEND', b''))
print(done, 'icons,', png.stat().st_size, 'bytes')
