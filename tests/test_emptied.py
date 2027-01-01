"""Which safe was emptied: only marked when it can't be another one. usage: test_emptied.py"""
import math, re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
LIB = HERE.parent / 'scripts/lib'; SRC = (LIB / 'leonidacollectibles_emptied.luau').read_text(encoding='utf-8')
MORE = (LIB / 'leonidacollectibles_more.luau').read_text(encoding='utf-8')
def safe(i): x, y, z = re.search(r'\{ "%s", (-?[\d.]+), (-?[\d.]+), (-?[\d.]+)' % i, MORE).groups(); return T(id=i, x=float(x), y=float(y), z=float(z))
WARE, TRAILER, CODE, LOW, HIGH = 'vd4e08e9fc8ab50fd', 'v07ba1656ed174270', 'v7dcd239b5a61ebbe', 'va3b16f8ecfe1e3b3', 'v82ace68a08e913b5'   # around the Weed Grow: the first is the one of Nico's test on 1 January 2027
class Game:
    def __init__(g, money=234932.0, settled=True):
        g.n, g.me, g.load, g.logs, g.opened, g.found = money, [0.0, 0.0, 0.0], False, [], [], T(); g.at = {i: safe(i) for i in (WARE, TRAILER, CODE, LOW, HIGH)}
        def open_(ids, where): [(g.opened.append(ids.get(i)), g.found.set(ids.get(i), True)) for i in range(1, ids.n() + 1)]
        G = dict(ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)), math=T(sqrt=math.sqrt, abs=abs), string=T(format=lambda f, *a: f % a))
        g.m = Lua(G).run(SRC, 'emptied')[0]
        g.m.get('use')(T(safes=T([T([g.at[CODE]]), T([g.at[WARE], g.at[TRAILER], g.at[LOW], g.at[HIGH]])]), money=lambda: g.n, player=lambda: list(g.me), loading=lambda: g.load, found=g.found, open=open_, log=g.logs.append))
        if settled: g.go(12)
    def go(g, seconds=2.0): [g.m.get('tick')(0.1) for _ in range(int(seconds * 10))]
    def to(g, i, dx=0.0, dy=0.0): s = g.at[i]; g.me = [s.get('x') + dx, s.get('y') + dy, s.get('z')]; g.go()
def test_nicos_safe():   # the total and the place of the player are those of Nico's two saves; the operation counted nothing
    g = Game(); g.me = [-1364.08, 7121.10, 32.13]; g.go(); assert g.opened == []
    g.me = [-1364.70, 7120.35, 32.13]; g.n = 237190.0; g.go(); assert g.opened == [WARE], g.opened; g.go(60); assert g.opened == [WARE]
def test_first_safe_ever(): g = Game(0.0); g.to(WARE, 1); g.n = 507.0; g.go(); assert g.opened == [WARE]   # a new game
def test_in_parts(): g = Game(); g.to(WARE, 1); g.n += 500; g.go(); g.n += 700; g.go(); assert g.opened == [WARE] and g.logs == []   # one stack after the other
def test_no_money(): g = Game(); g.to(WARE, 1); g.go(30); assert g.opened == [] and g.logs == []   # standing there is not enough
def test_filled_again():   # a safe marked before says nothing about the one beside it
    g = Game(); g.found.set(TRAILER, True); g.to(TRAILER, 0.3, 0.5); g.n += 500; g.go(); assert g.opened == [] and g.logs == [], g.opened
def test_two_side_by_side():
    g = Game(); g.to(TRAILER, 0.3, 0.5); g.n += 500; g.go(); assert g.opened == [TRAILER], g.opened   # the other one is 2.4 metres away
    g = Game(); g.to(TRAILER, -0.5, -0.7); g.n += 500; g.go(); assert g.opened == [TRAILER], g.opened
    g = Game(); g.to(TRAILER, -0.6, -1.05); g.n += 500; g.go(); assert g.opened == [] and 'more than one' in g.logs[0], (g.opened, g.logs)   # between the two
def test_elsewhere(): g = Game(); g.n += 500; g.go(); assert g.opened == [] and 'none we know' in g.logs[0]; g.to(WARE, 1); assert g.opened == []
def test_loading():   # the totals of two saves are not compared, also when the player stands at a safe in the loaded one
    g = Game(507.0); g.to(WARE, 1); g.load = True; g.go(1); g.n = 237190.0; g.load = False; g.go(20); assert g.opened == [] and g.logs == []
    g = Game(507.0); g.to(WARE, 1); g.m.get('reset')(); g.go(3); g.n = 237190.0; g.go(20); assert g.opened == [] and g.logs == []
    g = Game(237190.0); g.to(WARE, 1); g.n = 507.0; g.go(); assert g.opened == [] and g.logs == []   # an older save
def test_not_readable(): g = Game(None); g.to(WARE, 1); g.go(5); assert g.opened == [] and g.logs == []
def test_floors():   # two safes at the same place, 3 metres apart in height
    for i in (LOW, HIGH):
        for up in (0.0, 1.0): g = Game(); g.to(i, 0.8); g.me[2] += up; g.n += 500; g.go(); assert g.opened == [i], (up, g.opened)
def test_upstairs(): g = Game(); g.me = [-1365.1, 7121.1, 40.0]; g.go(); g.n += 500; g.go(); assert g.opened == []
def test_game_script():   # the counter is the one that went up in the save, and the owner is the story
    main = (HERE.parent / 'scripts/leonidacollectibles.luau').read_text(encoding='utf-8'); h = 0
    assert 'return stat("lifetimemoneyearned", "safe")' in main and 'parts.emptied.reset()' in main and 'parts.emptied.tick' in main
    for c in b'safe': h = (h + c) & 0xffffffff; h = (h + (h << 10)) & 0xffffffff; h ^= h >> 6
    h = (h + (h << 3)) & 0xffffffff; h ^= h >> 11; assert (h + (h << 15)) & 0xffffffff == 0xb383ef50
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_'): f(); print('ok', n)
