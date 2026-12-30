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
BOTTLE = [(21, 8.5), (27, 8.5), (27, 15), (34, 23), (34, 45), (14, 45), (14, 23), (21, 15)]
SHAPES = dict(
    clothes=lambda x, y: inside(SHIRT, x, y) and not oval(x, y, 24, 7.5, 5.5, 4.5),
    shoes=lambda x, y: inside(SHOE, x, y) and not 32.6 < y < 34.4 and not (abs(y - 20.5 - (x - 21) * .75 * -1) < .9 and 18 < x < 23.5) and not (abs(y - 24.5 - (x - 25) * -.75) < .9 and 22 < x < 27.5),
    bottle=lambda x, y: (20 < x < 28 and 3 < y < 7 or inside(BOTTLE, x, y)) and not (18.5 < x < 29.5 and 26 < y < 39),
    stalls=lambda x, y: oval(x, y, 13.5, 25, 10, 9) and y > 17 or oval(x, y, 34.5, 25, 10, 9) and y > 17 or 4 < x < 44 and 15.5 < y < 19.5)
def line(x, y, ax, ay, bx, by, r):
    u = max(0, min(1, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2))); return (x - ax - u * (bx - ax)) ** 2 + (y - ay - u * (by - ay)) ** 2 < r * r
BUTTONS = dict(   # only in the picture: signs on controller buttons
    ps_cross=lambda x, y: line(x, y, 8, 8, 40, 40, 3.4) or line(x, y, 40, 8, 8, 40, 3.4),
    ps_triangle=lambda x, y: line(x, y, 24, 6, 43, 38, 3.4) or line(x, y, 43, 38, 5, 38, 3.4) or line(x, y, 5, 38, 24, 6, 3.4),
    press=lambda x, y: inside([(6, 14), (42, 14), (24, 38)], x, y))
# The kinds of clothing on the cards of the stores, 24 x 24: only in the picture too. f: filled, a number: a line this wide.
PATHS = dict(
    jacket=('f', 'M8.5 2 3.6 4.6 1.5 17l3.3.7L5.6 13V22h5.6V8.2L8.5 2Zm7 0-2.7 6.2V22h5.6v-9l.8 4.7 3.3-.7L20.4 4.6 15.5 2Zm-5 0L12 5.6 13.5 2Z'),
    pants=('f', 'M5.5 2h13v3h-13Zm-.1 4.2h13.2L20 22h-5.6L12 10.5 9.6 22H4Z'),
    dress=('f', 'M7.6 2h2.1c.3 1.7 1.1 2.6 2.3 2.6S14 3.7 14.3 2h2.1l.6 6.2-1.9 3.1L20.5 20.5C18 21.6 15 22 12 22s-6-.4-8.5-1.5L8.9 11.3 7 8.2Z'),
    swim=('f', 'M3 7h18v4.2c-2.7.5-4.7 2-5.7 4.3-.6 1.3-.8 2.7-.9 4.5H9.6c-.1-1.8-.3-3.2-.9-4.5C7.7 13.2 5.7 11.7 3 11.2Z'),
    hat=('f', 'M4 14.5C4 8.7 7.5 5 12 5c4 0 7 2.8 7.7 7.2 2 .7 3.3 1.9 3.3 3.3 0 .8-.6 1.3-1.5 1.1-2.7-.6-5.3-.9-8-.9-3.3 0-6.2.4-8.3 1.3-.8.3-1.2-.2-1.2-.9Z'),
    mask=('f', 'M12 2c5 0 8.5 3.2 8.5 8.5C20.5 17 16.5 22 12 22S3.5 17 3.5 10.5C3.5 5.2 7 2 12 2ZM6.3 9.6c.2 2.2 1.3 3.3 3 3.3 1 0 1.7-.6 1.7-1.5 0-1.5-2-2.6-4.7-1.8Zm11.4 0c-2.7-.8-4.7.3-4.7 1.8 0 .9.7 1.5 1.7 1.5 1.7 0 2.8-1.1 3-3.3ZM9 16v1.8h6V16Z'),
    hanger=(2.2, 'M9.3 6.3c0-1.5 1.2-2.7 2.7-2.7 1.5 0 2.7 1.2 2.7 2.7 0 1.1-.6 2-1.5 2.4-.8.4-1.2.9-1.2 1.9L2.8 17c-.9.7-.5 2 .7 2h17c1.2 0 1.6-1.3.7-2L12 10.6'))
def lines(d): # the corners of each part of a path, on 48 x 48; curves in 8 steps
    out, cmd, x, y, bx, by = [], '', 0.0, 0.0, 0.0, 0.0; t = re.findall(r'[A-Za-z]|-?(?:\d*\.\d+|\d+)', d); i = 0
    def num(n): nonlocal i; v = [float(a) for a in t[i:i + n]]; i += n; return v
    while i < len(t):
        if t[i].isalpha(): cmd = t[i]; i += 1
        low = cmd.islower(); ox, oy = (x, y) if low else (0.0, 0.0); c = cmd.lower()
        if c == 'z': x, y = out[-1][0]; continue
        if c == 'm': a, b = num(2); x, y = ox + a, oy + b; out.append([(x, y)]); cmd = 'l' if low else 'L'; bx, by = x, y; continue
        if out[-1][-1] != (x, y): out.append([(x, y)])
        if c == 'l': a, b = num(2); x, y = ox + a, oy + b
        elif c == 'h': x = ox + num(1)[0]
        elif c == 'v': y = oy + num(1)[0]
        else:
            p = (x, y); q = [(ox + a, oy + b) for a, b in zip(*[iter(num(6 if c == 'c' else 4))] * 2)]
            if c == 's': q.insert(0, (2 * x - bx, 2 * y - by))
            for s in range(1, 8): u = s / 8; out[-1].append(tuple((1 - u) ** 3 * p[n] + 3 * (1 - u) ** 2 * u * q[0][n] + 3 * (1 - u) * u * u * q[1][n] + u ** 3 * q[2][n] for n in (0, 1)))
            (bx, by), (x, y) = q[1], q[2]; out[-1].append((x, y)); continue
        bx, by = x, y; out[-1].append((x, y))
    return [[(a * 2, b * 2) for a, b in part] for part in out]
def shape_of(how, d):
    parts = lines(d)
    if how == 'f': return lambda x, y: sum(inside(p, x, y) for p in parts) % 2 == 1
    return lambda x, y: any(line(x, y, *a, *b, how) for p in parts for a, b in zip(p, p[1:]) if a != b)
KINDS = {n: shape_of(*v) for n, v in PATHS.items()}
def draw(shape, n, k=4): # n x n, 0 to 1
    s = 48 / n / k
    return [sum(shape((x * k + i + .5) * s, (y * k + j + .5) * s) for i in range(k) for j in range(k)) / k / k for y in range(n) for x in range(n)]
def pins(text):
    out = ''
    for name, f in {**SHAPES, 'found': lambda x, y: line(x, y, 10, 25, 20, 35, 4) or line(x, y, 20, 35, 39, 13, 4)}.items():   # found: one for all lists, when VISE has no room for more pictures
        v = [round(a * 3) for a in draw(f, 48)]
        out += '    %s = "%s",\n' % (name, ''.join(AB[v[i] * 16 + v[i + 1] * 4 + v[i + 2]] for i in range(0, 48 * 48, 3)))
    out += '    guns = "%s",\n' % re.search(r'^    weapon = "([^"]+)"', text, re.M)[1]
    assert text.rstrip().endswith('}'); return text.rstrip()[:-1] + out + '}\n'
def outline(a, n=44, r=3.7): # of a drawn icon: its edge, as wide as r, and nothing in the middle
    near = [(i, j) for i in range(-4, 5) for j in range(-4, 5) if i * i + j * j <= r * r]
    get = lambda x, y: a[y * n + x] if 0 <= x < n and 0 <= y < n else 0
    return [a[y * n + x] * (1 - min(get(x + i, y + j) for i, j in near)) if a[y * n + x] else 0 for y in range(n) for x in range(n)]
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
    h += cell; rows += [bytearray(w * 4) for _ in range(cell)]; t = t.replace('h = 94', f'h = {h}'); assert f'h = {h}' in t   # one more line
    for name in [*SHAPES, 'guns', *BUTTONS, *KINDS, 'map_off']:   # map_off: can go on the map, and is not
        k = len(names); assert name not in names and k < cols * 3; names.append(name); X, Y = k % cols * cell + 1, k // cols * cell + 1
        mx, my = names.index('map') % cols * cell + 1, names.index('map') // cols * cell + 1
        v = None if name == 'guns' else outline([rows[my + y][(mx + x) * 4 + 3] / 255 for y in range(44) for x in range(44)]) if name == 'map_off' else draw({**SHAPES, **BUTTONS, **KINDS}[name], 44)
        fx, fy = names.index('weapon') % cols * cell + 1, names.index('weapon') // cols * cell + 1
        for y in range(44):
            for x in range(44):
                rows[Y + y][(X + x) * 4:(X + x) * 4 + 4] = bytes((255, 255, 255, round(v[y * 44 + x] * 255))) if v else bytes(rows[fy + y][(fx + x) * 4:(fx + x) * 4 + 4])
        t = t.replace('} }', '    "%s",\n} }' % name)
    chunk = lambda tag, d: struct.pack('>I', len(d)) + tag + d + struct.pack('>I', zlib.crc32(tag + d))
    png.write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(b''.join(b'\0' + bytes(r) for r in rows), 9)) + chunk(b'IEND', b''))
    luau.write_text(t, encoding='utf-8', newline='\n')
def add(lib):
    p = lib / 'leonidacollectibles_icons.luau'; p.write_text(pins(p.read_text(encoding='utf-8').replace('\r\n', '\n')), encoding='utf-8', newline='\n')
    l = lib / 'leonidacollectibles_art.luau'; l.write_text(l.read_text(encoding='utf-8').replace('\r\n', '\n'), encoding='utf-8', newline='\n'); art(lib / 'leonidacollectibles_art.png', l)
