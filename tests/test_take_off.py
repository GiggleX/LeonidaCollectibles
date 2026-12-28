"""A tick from the map: only its own icons go, the lists stay in step. Runs parts.take_off out of the built script.
usage: python -X utf8 -I tests/test_take_off.py"""
import re, sys
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from source import whole
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
src = whole(HERE.parent / 'scripts').replace('\t', '    ')
code = src[src.index('function parts.take_off'):src.index('-- Found since the last look')].replace('(spot: Spot)', '(spot)').replace('local s: any', 'local s').replace('n += 1', 'n = n + 1')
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
code = src[src.index('function parts.clear_found'):src.index('function parts.on_the_map')].replace('n += cat.found', 'n = n + cat.found').replace('local gone: { any }, seen: { [string]: boolean } = {}, {}', 'local gone, seen = {}, {}').replace(' :: any)', ')')
def clear(before, now, ready=True, more=None, ids='bc', far=dict(a=1.0, b=9.0, c=5.0, d=7.0, e=6.0)):
    off = []; sp = {i: T(id=i) for i in 'abcde'}; import math
    g = dict(cats=T([T(found=now)]), found=T(**{i: True for i in ids}), shades=T([T(view=1, spots=T([sp[i] for i in 'abde'])), T(view=1, next=3, spots=T([sp['c']])), T(view=3, spots=T([sp['c']]))]), parts=T(found_before=before, clear_more=more, load=T(done=ready), take_off=lambda s: off.append(s.get('id'))),
        ipairs=lambda t: iter([[i, t.get(i)] for i in range(1, t.n() + 1)]), distance=lambda s, e=None: far[s.get('id')], math=T(min=min, huge=1e308), table=T(remove=remove, insert=lambda t, v: t.set(t.n() + 1, v)))
    Lua(g).run(code + chr(10) + 'parts.clear_found()', 'clear'); assert g['parts'].get('found_before') == now; return off, g['parts'].get('clear_more')
assert clear(4, 5) == (['b'], False) and clear(5, 5)[0] == clear(None, 5)[0] == clear(5, 4)[0] == clear(4, 5, False)[0] == []
assert clear(1, 90, ids='abde') == (['a', 'e', 'd'], True) and clear(90, 90, more=True, ids='b') == (['b'], False)   # the closest first, the rest with the next look
print('ok   clear_found')
