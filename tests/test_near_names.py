"""The names of the icons around the cursor: the fast way has to find the same as projecting every icon.
usage: python -X utf8 -I tests/test_near_names.py"""
import math, random, re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
src = (HERE.parent / 'scripts/lib/leonidacollectibles_hover.luau').read_text(encoding='utf-8')
cut = lambda a, b: src[src.index(a):src.index(b)]
near = float(re.search(r'^local NEAR = ([\d.]+)', src, re.M)[1])
code = f'local names = {{}}\nlocal NEAR = {near}\n' + cut('local function project(', 'local function look(') + cut('local DOWN, UP, LIFT', '-- The card ---') + '\nreturn { near = names_near, names = names }\n'
g = dict(buffer=T(readf32=lambda b, o: b[int(o) // 4]), math=T(abs=abs, min=min, max=max), table=T(clear=lambda t: t.d.clear()), pairs=lambda t: iter([[k, v] for k, v in list(t.d.items())]))
lib = Lua(g).run(code, 'near')[0]
def project(m, v, x, y, z):
    w = m[3] * x + m[7] * y + m[11] * z + m[15]
    return None if not w > 0.0001 else ((m[0] * x + m[4] * y + m[8] * z + m[12]) / w / v['w'], (m[1] * x + m[5] * y + m[9] * z + m[13]) / w / v['h'])
def slow(m, v, pins, w, h):
    k, out = h / 1080, set(); x, y = v['x'] * w, v['y'] * h
    for p in pins:
        a, b = project(m, v, p[0], p[1], v['z'] - 30), project(m, v, p[0], p[1], v['z'] + 150)
        if p[2] is None or a is None or b is None or abs(a[0] * w - x) >= 500 * k or abs(a[1] * h - y) >= 500 * k: continue
        ax, ay, bx, by = a[0] * w, a[1] * h, b[0] * w, b[1] * h - 28 * k; dx, dy = bx - ax, by - ay; long = dx * dx + dy * dy
        u = max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / long if long > 0.001 else 0))
        if (x - ax - u * dx) ** 2 + (y - ay - u * dy) ** 2 < (near * k) ** 2: out.add(p[2])
    return out
random.seed(7); found = behind = 0
for round_ in range(120):
    # a camera above the map, tilted, turned and zoomed at random; the map made for 1920 x 1080 and shown at another size
    zoom, tilt, turn = random.uniform(300, 6000), random.choice([0, random.uniform(0, 1.2)]), random.uniform(0, 6.3) if round_ % 2 else 0
    cx, cy, f = random.uniform(-4000, 4000), random.uniform(-4000, 4000), 1200
    c, s, ct, st = math.cos(turn), math.sin(turn), math.cos(tilt), math.sin(tilt)
    right, up, back = (c, s, 0), (-s * ct, c * ct, st), (s * st, -c * st, ct)      # rows of the camera
    dot = lambda a, b: sum(i * j for i, j in zip(a, b)); eye = (cx + back[0] * zoom, cy + back[1] * zoom, back[2] * zoom)
    X = [f * right[i] - 960 * back[i] for i in range(3)]; Y = [-f * up[i] - 540 * back[i] for i in range(3)]; W = [-back[i] for i in range(3)]
    m = [0.0] * 16
    for i in range(3): m[i * 4], m[i * 4 + 1], m[i * 4 + 3] = X[i], Y[i], W[i]
    m[12], m[13], m[15] = -dot(X, eye), -dot(Y, eye), -dot(W, eye)
    v = dict(x=random.uniform(0.1, 0.9), y=random.uniform(0.1, 0.9), z=random.uniform(-5, 40), w=1920.0, h=1080.0); w, h = random.choice([(1920, 1080), (2560, 1440), (3440, 1440)])
    pins = [(random.uniform(-6000, 6000), random.uniform(-6000, 6000), f'n{i}' if i % 9 else None) for i in range(400)]
    want = slow(m, v, pins, w, h); behind += sum(project(m, v, p[0], p[1], v['z'] - 30) is None for p in pins)
    lv = T(m=T(**{}), **v); [lv.get('m').set(i + 1, x) for i, x in enumerate(m)]
    at = T(n=len(pins), xy=[v for p in pins for v in p[:2]], name=lambda i: pins[int(i) - 1][2] or None)
    lib.get('near')(lv, at, w, h); got = {k for k in lib.get('names').d}
    assert got == want, (round_, got ^ want); found += len(want)
assert found > 100 and behind > 100, (found, behind)
print('ok', found, 'names,', behind, 'behind the camera')
