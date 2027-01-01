"""A tick from the map: only its own icons go, the lists stay in step. Runs parts.take_off out of the built script.
usage: python -X utf8 -I tests/test_take_off.py"""
import re, sys
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from source import whole
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
src = whole(HERE.parent / 'scripts').replace('\t', '    ')
code = src[src.index('function parts.take_off'):src.index('-- Found since the last look')].replace('(spot: Spot)', '(spot)')
def remove(t, i): v = t.get(i); n = t.n(); [t.set(j, t.get(j + 1)) for j in range(int(i), n + 1)]; return v
gone, told, mini = [], [], T(a=T(id=77)); g = dict(parts=T(), mini=mini, PINS=T(remove=gone.append), FIT=T(gone=lambda s: told.append(s.get('id')))); Lua(g).run(code, 'take_off')
for w in 'ab': g['parts'].get('take_off')(T(id=w))
assert (gone, told, mini.get('a')) == ([77], ['a', 'b'], None)   # the lists' own markers are leonidacollectibles_fit's
print('ok   take_off')
code = src[src.index('function parts.clear_found'):src.index('function parts.on_the_map')].replace('n += cat.found', 'n = n + cat.found').replace('local gone: { any }, seen: { [string]: boolean } = {}, {}', 'local gone, seen = {}, {}').replace(' :: any)', ')').replace('local spots: { Spot } = if s.view == 1 and s.all == nil then s.spots or {} else {}', 'local spots = {}; if s.view == 1 and s.all == nil then spots = s.spots end').replace('left -= #spots - at + 6', 'left = left - (#spots - at + 6)')
def clear(before, now, ready=True, more=None, ids='bc', far=dict(a=1.0, b=9.0, c=5.0, d=7.0, e=6.0)):
    off = []; sp = {i: T(id=i) for i in 'abcde'}; import math
    g = dict(cats=T([T(found=now)]), found=T(**{i: True for i in ids}), shades=T([T(view=1, spots=T([sp[i] for i in 'abde'])), T(view=1, all=1, spots=T([sp['c']])), T(view=3, spots=T([sp['c']]))]), parts=T(found_before=before, clear_more=more, load=T(done=ready), take_off=lambda s: off.append(s.get('id'))),
        ipairs=lambda t: iter([[i, t.get(i)] for i in range(1, t.n() + 1)]), distance=lambda s, e=None: far[s.get('id')], math=T(min=min, max=max, huge=1e308), table=T(remove=remove, insert=lambda t, v: t.set(t.n() + 1, v)))
    Lua(g).run(code + chr(10) + 'parts.clear_found()', 'clear'); assert g['parts'].get('found_before') == now; return off, g['parts'].get('clear_more')
assert clear(4, 5) == (['b'], False) and clear(5, 5)[0] == clear(None, 5)[0] == clear(5, 4)[0] == clear(4, 5, False)[0] == []
assert clear(1, 90, ids='abde') == (['a', 'e', 'd'], True) and clear(90, 90, more=True, ids='b') == (['b'], False)   # the closest first, the rest with the next look
print('ok   clear_found')
