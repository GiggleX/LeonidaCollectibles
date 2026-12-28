"""Moving through a list with headings: never on one, every entry reached, both ways.
usage: python -X utf8 -I tests/test_heads.py"""
import re, sys
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from source import whole
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
src = whole(HERE.parent / 'scripts').replace('\t', '    ')
cut = lambda a, b: src[src.index(a):src.index(b, src.index(a))]
code = cut('function parts.past_head(', '-- The page as rows') + cut('function parts.fold()', 'local function keep_in_view') + cut('local function step(', 'local function go_nearest')
code = re.sub(r'\): (?:\(number, number\)|number)\n', ')\n', re.sub(r'(\w+): (?:number|any)(?=[,)])', r'\1', code)).replace(' :: any', '')
move = cut('    local from = parts.row()', '    if Input.pressed("tab_left")')
code += 'function parts.build() ' + cut('        parts.sorts, parts.how, parts.tops = { "name" }', '        return\n').replace('parts.missed.rows(open_cat, filter, list)', '') + ' end\nfunction parts.press()\nlocal _, more = parts.fold()\n' + move + '\nend\nfunction parts.now() return parts.at, spot_i, line_i end\n'
def run(kinds, keys):
    now = {}; items = []
    for n in kinds: items += [T(head=True)] + [T() for _ in range(n)]
    lines = T([T(), T(), T()]); line = lines.get(2)
    parts = T(at='spot', open_line=line, tops=1)
    find = lambda t, v: next((i for i in range(1, t.n() + 1) if t.get(i) is v), None)
    g = dict(parts=parts, list=T(items), PAGES=T([T(lines=lines)]), lines=lines, open_cat=T(), Input=T(pressed=lambda k: k == now.get('k')), table=T(find=find),
             math=T(max=max, min=min, clamp=lambda v, a, b: max(a, min(v, b))))
    Lua(g).run('local spot_i, line_i, page_i = 1, 2, 1\n' + code, 'heads'); parts.get('build')(); out = [tuple(parts.get('now')())]
    for k in keys: now['k'] = k; parts.get('press')(); out.append(tuple(parts.get('now')()))
    return out
down = run([2, 1], ['down'] * 5); assert down == [('spot', 2, 2), ('spot', 3, 2), ('spot', 5, 2), ('line', 5, 3), ('line', 5, 1), ('line', 5, 2)], down
up = run([2, 1], ['down', 'down', 'up', 'up', 'up', 'up']); assert [u[:2] for u in up] == [('spot', 2), ('spot', 3), ('spot', 5), ('spot', 3), ('spot', 2), ('show', 1), ('line', 1)], up
again = run([1], ['up', 'down']); assert [u[:2] for u in again] == [('spot', 2), ('show', 1), ('spot', 2)], again
assert run([], ['down'])[0][0] == 'spot'
print('ok   headings are passed over')
