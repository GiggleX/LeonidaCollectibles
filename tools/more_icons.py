"""Our own icons for the stores, added to CompletionistVI's: a shirt, a shoe and sunglasses. Gun stores take its weapon."""
import re, struct, zlib
AB = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+-"
def inside(poly, x, y):
    on = False
    for (ax, ay), (bx, by) in zip(poly, poly[1:] + poly[:1]):
        if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax: on = not on
    return on
oval = lambda x, y, cx, cy, rx, ry: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 1
SHIRT = [(16, 8), (32, 8), (44, 16), (39, 25), (34, 22), (34, 41), (14, 41), (14, 22), (9, 25), (4, 16)]
SHOE = [(5, 38), (5, 17), (12, 21), (19, 13), (24, 20), (30, 25), (40, 27), (44, 32), (44, 38)]
SHAPES = dict(
    clothes=lambda x, y: inside(SHIRT, x, y) and not oval(x, y, 24, 7.5, 5.5, 4.5),
    shoes=lambda x, y: inside(SHOE, x, y) and not 32.6 < y < 34.4 and not (abs(y - 20.5 - (x - 21) * .75 * -1) < .9 and 18 < x < 23.5) and not (abs(y - 24.5 - (x - 25) * -.75) < .9 and 22 < x < 27.5),
    stalls=lambda x, y: oval(x, y, 13.5, 25, 10, 9) and y > 17 or oval(x, y, 34.5, 25, 10, 9) and y > 17 or 4 < x < 44 and 15.5 < y < 19.5)
def draw(shape, n, k=4): # n x n, 0 to 1
    s = 48 / n / k
    return [sum(shape((x * k + i + .5) * s, (y * k + j + .5) * s) for i in range(k) for j in range(k)) / k / k for y in range(n) for x in range(n)]
def pins(text):
    out = ''
    for name, f in SHAPES.items():
        v = [round(a * 3) for a in draw(f, 48)]
        out += '    %s = "%s",\n' % (name, ''.join(AB[v[i] * 16 + v[i + 1] * 4 + v[i + 2]] for i in range(0, 48 * 48, 3)))
    out += '    guns = "%s",\n' % re.search(r'^    weapon = "([^"]+)"', text, re.M)[1]
    assert text.rstrip().endswith('}'); return text.rstrip()[:-1] + out + '}\n'
def art(png, luau):
    b = png.read_bytes(); at, data, w, h = 8, b'', 0, 0
    while at < len(b):
        n, tag = struct.unpack_from('>I4s', b, at); body = b[at + 8:at + 8 + n]; at += 12 + n
        if tag == b'IHDR': w, h, bits, kind = struct.unpack_from('>IIBB', body); assert (bits, kind) == (8, 6) and body[12] == 0
        if tag == b'IDAT': data += body
    data, rows, last = zlib.decompress(data), [], bytearray(w * 4)
    for y in range(h):
        f, r = data[y * (w * 4 + 1)], bytearray(data[y * (w * 4 + 1) + 1:(y + 1) * (w * 4 + 1)])
        for i in range(w * 4):
            a, u, c = r[i - 4] if i > 3 else 0, last[i], last[i - 4] if i > 3 else 0
            if f == 4: p = a + u - c; pa, pb, pc = abs(p - a), abs(p - u), abs(p - c); g = a if pa <= pb and pa <= pc else u if pb <= pc else c
            else: g = (0, a, u, (a + u) // 2)[f]
            r[i] = (r[i] + g) & 255
        rows.append(r); last = r
    t = luau.read_text(encoding='utf-8'); names = re.findall(r'^    "([^"]+)",', t, re.M); cell, cols = 46, 44; assert 'cell = 46, cols = 44' in t
    for name in [*SHAPES, 'guns']:
        k = len(names); assert name not in names and k < cols * 2; names.append(name); X, Y = k % cols * cell + 1, k // cols * cell + 1
        v = None if name == 'guns' else draw(SHAPES[name], 44)
        fx, fy = names.index('weapon') % cols * cell + 1, names.index('weapon') // cols * cell + 1
        for y in range(44):
            for x in range(44):
                rows[Y + y][(X + x) * 4:(X + x) * 4 + 4] = bytes((255, 255, 255, round(v[y * 44 + x] * 255))) if v else bytes(rows[fy + y][(fx + x) * 4:(fx + x) * 4 + 4])
        t = t.replace('} }', '    "%s",\n} }' % name)
    chunk = lambda tag, d: struct.pack('>I', len(d)) + tag + d + struct.pack('>I', zlib.crc32(tag + d))
    png.write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(b''.join(b'\0' + bytes(r) for r in rows), 9)) + chunk(b'IEND', b''))
    luau.write_text(t, encoding='utf-8', newline='\n')
def add(lib):
    p = lib / 'completionist_icons.luau'; p.write_text(pins(p.read_text(encoding='utf-8').replace('\r\n', '\n')), encoding='utf-8', newline='\n')
    l = lib / 'completionist_art.luau'; l.write_text(l.read_text(encoding='utf-8').replace('\r\n', '\n'), encoding='utf-8', newline='\n'); art(lib / 'completionist_art.png', l)
