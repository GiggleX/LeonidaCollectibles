"""The game's list of opened containers: nothing is ticked when it can't be right. The rest is in the runner's before.test.luau. usage: test_world.py"""
import math, struct, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
SRC = (HERE.parent / 'scripts/lib/leonidacollectibles_world.luau').read_text(encoding='utf-8')
BASE, ROWS = 0x140000000, 0x30000000; A, B = 0x30c4edff75b22870, 0x37a9bc8371c02112
class Game:
    def __init__(g, base=BASE, head=None, readable=True):
        g.rows, g.head, g.base, g.readable, g.logs, g.ticks, g.me, g.reads, g.load = [], head, base, readable, [], [], (0, 0), 0, False
        g.flags = {}; g.found = T(); g.spots = T([T(id=f's{i}', x=float(i * 100), y=0.0, z=5.0) for i in range(30)])
        def read(at, n):
            assert 1 <= n <= 4096; g.reads += 1; at = int(at)
            if not g.readable: return None
            if at == BASE + 0x76D47D8: return struct.pack('<IIQ', *(g.head or (4096, len(g.rows), ROWS)))
            data = b''.join(struct.pack('<QfffI', m, x, y, z, g.flags.get((m, x, y), 0)) for m, x, y, z in g.rows); return data[at - ROWS:at - ROWS + int(n)]
        def tick(new, old): [(g.ticks.append(('old ' if old else '') + s.get('id')), g.found.set(s.get('id'), True)) for s in (new.get(i) for i in range(1, new.n() + 1))]
        G = dict(vise=T(memory=T(read=read)), buffer=T(readu32=lambda b, o: struct.unpack_from('<I', b, int(o))[0], readf32=lambda b, o: struct.unpack_from('<f', b, int(o))[0]),
                 pairs=lambda t: iter([[k, v] for k, v in list(t.d.items())]), ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)), math=T(min=min, abs=abs, sqrt=math.sqrt),
                 string=T(format=lambda f, *a: f % a), table=T(insert=lambda t, v: t.set(t.n() + 1, v), sort=lambda t: None, concat=lambda t, s, a, b: s.join(t.get(i) for i in range(int(a), int(b) + 1)),
                 remove=lambda t, i: g.pop(t)))
        g.m = Lua(G).run(SRC, 'world')[0]; g.m.get('use')(T(spots=g.spots, safes=T([T([T(id=f'v{i}', x=float(i * 100 + 50), y=0.0, z=5.0) for i in range(3)]), T([T(id='v9', x=0.0, y=20.0, z=5.0)])]), base=lambda: g.base, player=lambda: list(g.me), loading=lambda: g.load, found=g.found, tick=tick, log=g.logs.append))
    def pop(g, t):
        v = [t.get(i) for i in range(1, t.n() + 1)]; t.d.clear(); [t.set(i, x) for i, x in enumerate(v[1:], 1)]; return v[0]
    def go(g, n=200): [g.m.get('tick')(0.1) for _ in range(n)]
def test_new_and_old():
    g = Game(); g.rows = [(A, 100, 0, 5), (A, 150, 1, 5)] + [(7, 1, 2, 3)] * 500; g.go(12); assert g.ticks == []; g.go(); assert g.ticks == ['old s1'] and any('no place of ours' in l and '30c4edff 150.00 1.00 5.00 0' in l for l in g.logs), (g.ticks, g.logs)
    g.rows += [(B, 0, 0.05, 5), (A, 900, 0, 5), (A, 10, 0, 5), (A + (1 << 32), 0, 0, 5)]; g.go(); assert g.ticks == ['old s1', 's0'], g.ticks
    g.rows = []; g.go(); assert g.found.get('s1') and g.found.get('s0')   # gone from the list: the ticks stay
def test_safes():   # an opened safe is a row at its place with the lowest flag; the same row without it is something else, and so is one that is further away
    g = Game(); g.rows = [(77, 150, 0.04, 5), (78, 250, 0, 5)]; g.flags = {(77, 150, 0.04): 1, (78, 250, 0): 2}; g.go(); assert g.ticks == ['old v1'], g.ticks
    g.rows += [(77, 0.03, 20, 5), (77, 51.5, 0, 5)]; g.flags |= {(77, 0.03, 20): 9, (77, 51.5, 0): 1}; g.go(); assert g.ticks == ['old v1', 'v9'], g.ticks   # beside it: just opened
    g.me = (5000, 0); g.rows += [(77, 50, 0, 5)]; g.flags[77, 50, 0] = 1; g.go(300); assert g.ticks == ['old v1', 'v9'], g.ticks   # far away: not by the player
    g = Game(); g.rows = [(77, 100, 0, 5)]; g.flags = {(77, 100, 0): 1}; g.go(); assert g.ticks == []   # a container is never told by the flag
def test_list_of_the_save_before():   # it changes just after loading: nothing of it is ticked
    g = Game(); g.me = (5000, 5000); g.rows = [(A, 100, 0, 5), (A, 300, 0, 5)]; g.go(5); g.rows = [(A, 300, 0, 5)]; g.go(); assert g.ticks == ['old s3'], g.ticks
def test_near():   # the list is only read near a container, once more after leaving, and what was opened there counts
    g = Game(); g.go(300); g.me = (5000, 5000); g.go(100); n = g.reads; g.go(1200); assert g.reads == n, 'read far away'
    g.me = (100, 10); g.go(10); assert g.reads > n; n = g.reads; g.go(100); assert 1 <= g.reads - n <= 4, g.reads - n
    g.rows = [(A, 100, 0, 5)]; g.go(1); g.me = (5000, 5000); g.go(80); assert g.ticks == ['s1'], g.ticks   # opened, and gone at once
    n = g.reads; g.go(600); assert g.reads == n
    for k in range(60):                                # whenever it is opened between two rounds
        g = Game(); g.me = (5000, 5000); g.go(300); g.me = (200, 0); g.go(7 + k); g.rows = [(A, 200, 0, 5)] + [(7, 1, 2, 3)] * 400; g.go(5); g.me = (5000, 0); g.go(120); assert g.ticks == ['s2'], (k, g.ticks)
def test_list_moved():   # the read fails in the middle of a round: who was near is not forgotten
    g = Game(); g.go(300); g.me = (100, 0); g.go(10); g.rows = [(7, 1, 2, 3)] * 500 + [(A, 100, 0, 5)]; g.go(3); g.me = (5000, 0); g.go(37); n = g.reads
    while g.reads < n + 2: g.go(1)
    g.readable = False; g.go(1); g.readable = True; g.go(120); assert g.ticks == ['s1'], g.ticks
def test_loading():   # another save: near in the last one is not near in this one
    g = Game(); g.go(300); g.me = (100, 0); g.go(10); g.load = True; g.me = (5000, 0); g.rows = [(A, 100, 0, 5)]; g.go(10); g.load = False; g.go(200); assert g.ticks == [], g.ticks
def test_many(): g = Game(); g.rows = [(A, i * 100, 0, 5) for i in range(30)]; g.go(); assert 'before: 30 in' in g.logs[0] and '30 of them' in g.logs[0] and len(g.logs) == 5 and sorted(g.ticks) == sorted(f'old s{i}' for i in range(30)), g.logs
def test_not_the_list():
    for head in ((4096, 5000, ROWS), (1 << 30, 5, ROWS), (4096, 5, 3), (4096, 5, 0), (4096, 5, 1 << 62)):
        g = Game(head=head); g.go(); assert g.reads == 1 and len(g.logs) == 1 and 'by hand' in g.logs[0], (head, g.logs)
def test_other_build(): g = Game(base=None); g.go(); assert g.reads == 0 and g.logs == []
def test_codes():   # every garage has its place, and every wreck and car its codes
    import re; w = Game().m; lib = HERE.parent / 'scripts/lib'; ids = lambda f, i: re.findall(r'^\{ "([^"]+)"', (lib / f'leonidacollectibles_{f}.luau').read_text(encoding='utf-8').split(f'{{ id = "{i}"')[1].split('\n} }')[0], re.M)
    g = ids('more', 'garage'); assert len(g) == 21 and {w.get('places').get(i) for i in g} >= {0xdb6118b4} and len({w.get('places').get(i) for i in g} - {None}) == 21
    n = [len(re.findall(i + r'"\] = "([^"]+)"', SRC)[0].split()) for i in ids('lists', 'dive')]; assert sorted(n) == [4, 5, 5, 6, 6, 6, 6, 7], n
    codes = re.findall(r'\b[0-9a-f]{8}\b', SRC.split('local whole = {')[1].split('\n}')[0]); assert len(codes) == len(set(codes)) == 60
    cars = [re.sub(r'_\d+$', '', i) for i in ids('lists', 'wyman')]; assert {c: cars.count(c) for c in cars} == {c: len(re.findall(re.escape(c) + r'"\] = "([^"]+)"', SRC)[0].split()) for c in set(cars)}
def test_unreadable(): g = Game(readable=False); g.go(400); assert g.reads == 5 and len(g.logs) == 1
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f): f(); print('ok  ', n)
