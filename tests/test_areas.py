"""Animals and fish on the map: which places get a pin. Runs parts.shade_areas out of the built script, on the real lists.
usage: python -X utf8 -I tests/test_areas.py"""
import re, sys
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from source import whole
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
S = HERE.parent / 'scripts'
src = whole(S).replace('\t', '    '); code = src[src.index('parts.area_pins, parts.area_moved'):src.index('-- Every found spot of a list, or all of them:')]
for a, b in ((r'\(on :: any\)', 'on'), (r' :: (\{ \w+ \}|number\?|any)', ''), (r'local (\w+): \{ Spot \}, ', r'local \1, '), (r'local (\w+): \{ Spot \} ', r'local \1 '), (r'(cat|view): \w+', r'\1'),
             (r'\(if want then view ~= 1 else view ~= 2\)', '(want and view ~= 1 or not want and view ~= 2)'), (r'if more then (\{ px, py \}) else nil', r'more and \1 or nil'), (r'\((spots|s): (?:any|\{ any \})\)(: \{ number \})?', r'(\1)')): code = re.sub(a, b, code)
animals = (S / 'lib/leonidacollectibles_animals.luau').read_text(encoding='utf-8')
for lid in ('animal', 'fish'):
    part = animals.split(f'id = "{lid}"')[1].split('\n{ id = ')[0]; out = []
    spots = T([T(id=m[1], areas=T([float(v) for v in m[2].split(',')])) for m in re.finditer(r'^\{ "([^"]+)".*?areas = \{([^}]*)\}', part, re.M)])
    for found in (0, 67 if lid == 'animal' else 5):
        out.clear(); done = T(**{spots.get(i + 1).get('id'): True for i in range(found)})
        g = dict(parts=T(pack=T(list=lambda a: a)), found=done, px=-900.0, py=900.0, set=T(size=0), L=lambda s: s, UI=T(notify=lambda *a: None), unshade=lambda k: None,
                 math=T(huge=float('inf')), table=T(insert=lambda t, v: t.set(t.n() + 1, v)), ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)),
                 shade=lambda k, n, at, c, sp, a: out.append((at, sp, T())) or out[-1][2])
        lua = Lua(g); lua.run(code, 'areas'); g['parts'].get('shade_areas')(T(id=lid, name=lid, spots=spots), 1)
        at, sp, on = out[0]; ids = [sp.get(i + 1).get('id') for i in range(sp.n())]; pos = [(ids[i], at.get(i * 4 + 1), at.get(i * 4 + 2)) for i in range(len(ids))]
        kinds = spots.n() - found; places = sum(spots.get(i + 1).get('areas').n() // 4 for i in range(found, spots.n()))
        assert at.n() == 4 * len(ids) and len(set(ids)) == kinds and len(set(pos)) == len(pos), (at.n(), len(ids), len(set(ids)), kinds)
        print('ok  ', lid, kinds, 'to find,', len(ids), 'pins of', places, 'places, the rest later:', on.get('from') is not None)
