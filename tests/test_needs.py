"""The start message about an old VISE: only when something the mod uses is not there.
usage: python -X utf8 -I tests/test_needs.py"""
import re, sys
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from source import whole
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
main = whole(HERE.parent / 'scripts').replace('\t', '    '); a = main.index('function parts.lacks('); src = main[a:main.index('\nend\n', a) + 4].replace('(v: any): { string }', '(v)')
names = re.findall(r'"([a-z]+\.[a-z_]+)"', src); assert len(names) == 24 and len(set(names)) == 24
def pcall(f, *a):
    try: r = f(*a); return [True] + (r if isinstance(r, list) else [r])
    except Exception as e: return [False, str(e)]
def lacks(have):
    v = T()
    for n in have:
        g, f = n.split('.')
        if v.get(g) is None: v.set(g, T())
        v.get(g).set(f, 1)
    v.set('version', lambda: T(version='0.2.0'))   # what every VISE says, also 1.1.0
    parts = T(); Lua(dict(parts=parts, pcall=pcall, ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)), string=T(match=lambda s, p: s.split('.')), table=T(insert=lambda t, x: t.set(t.n() + 1, x)))).run(src, 'lacks')
    r = parts.get('lacks')(v); r = r[0] if isinstance(r, list) else r; return [r.get(i) for i in range(1, r.n() + 1)]
assert lacks(names) == []
assert lacks([n for n in names if n != 'ui.draw_game_atlas']) == ['ui.draw_game_atlas']
assert lacks([n for n in names if not n.startswith('gameui.')]) == ['gameui.game_atlas', 'gameui.mission_flag']
assert '.version().version' not in main
print('ok   needs')
