"""A tick from the map: only its own icons go, the lists stay in step. Runs parts.take_off out of the built script.
usage: python -X utf8 -I tests/test_take_off.py"""
import re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
src = (HERE.parent / 'scripts/completionist.luau').read_text(encoding='utf-8')
code = src[src.index('function parts.take_off'):src.index('function parts.after_marks')].replace('(spot: Spot)', '(spot)').replace('local s: any', 'local s').replace('n += 1', 'n = n + 1')
def remove(t, i): v = t.get(i); n = t.n(); [t.set(j, t.get(j + 1)) for j in range(int(i), n + 1)]; return v
def run(which, view=1, nxt=None):
    a, b, c = (T(id=i) for i in 'abc'); spots = [a, b, a, c]; gone, off = [], []
    s = T(key='list-x', view=view, spots=T(spots[:]), ids=T([11, 12, 13, 14]), all=T([False] * 4), at=T([float(i * 10 + k) for i in range(4) for k in range(4)]))
    if nxt: s.set('next', nxt)
    mini = T(a=T(id=77)); g = dict(parts=T(), shades=T([s]), mini=mini, PINS=T(remove=gone.append), log=lambda t: None, unshade=off.append, string=T(format=lambda *x: ''), table=T(remove=remove))
    lua = Lua(g); lua.run(code, 'take_off')
    for w in which: g['parts'].get('take_off')({'a': a, 'b': b, 'c': c}[w])
    L = lambda t: [t.get(i + 1) for i in range(t.n())]
    return sorted(gone), [x.get('id') for x in L(s.get('spots'))], L(s.get('ids')), [int(v) for v in L(s.get('at'))][::4], off
assert run('a') == ([11, 13, 77], ['b', 'c'], [12, 14], [10, 30], []), run('a')
assert run('b') == ([12], ['a', 'a', 'c'], [11, 13, 14], [0, 20, 30], [])
assert run('abc')[1:] == ([], [], [], ['list-x'])
assert run('b', view=3)[2] == [11, 12, 13, 14] and run('b', nxt=2)[2] == [11, 12, 13, 14]
print('ok   take_off')
