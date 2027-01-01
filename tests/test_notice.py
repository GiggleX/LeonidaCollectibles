"""The mod's messages: whole text, time only while seen, at the foot of the open menu, never over a cutscene.
usage: python -X utf8 -I tests/test_notice.py"""
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T, BOLD
src = (HERE.parent / 'scripts/lib/leonidacollectibles_notice.luau').read_text(encoding='utf-8')
IMAGE = [None]   # what leonidacollectibles_layer's image() does
import re
from test_wide import base
base()
LETTERS = T(pieces=lambda s: T([v for w in s.split() for v in (' ', w)]), **BOLD)
def world():
    on = dict(open=False, hidden=False); out = []
    def remove(t, i): 
        v = [t.get(k) for k in range(1, t.n() + 1)]; v.pop(int(i) - 1)
        n = len(v) + 1
        for k, x in enumerate(v): t.set(k + 1, x)
        t.set(n, None)
    def insert(t, *a):
        v = [t.get(k) for k in range(1, t.n() + 1)]; v.insert(int(a[0]) - 1 if len(a) > 1 else len(v), a[-1])
        for k, x in enumerate(v): t.set(k + 1, x)
    g = dict(math=T(min=min, max=max), table=T(insert=insert, remove=remove), tostring=str, string=base()['string'], require=lambda n: LETTERS if n.endswith('letters') else T(image=lambda *a: IMAGE[0](*a)), ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)))
    m = Lua(g).run(src, 'notice'); m = m[0] if isinstance(m, list) else m
    m.set('open', lambda: on['open']); m.set('hidden', lambda: on['hidden'])
    asked = []
    def text(s, x, y, o): out.append((s, o.get('size')))
    def measure(s, size, face): asked.append(s); return len(s) * 10.0
    m.asked = asked
    draw = m.pen = T(text=text, measure=measure, line_height=lambda *a: 25.0, font_source=lambda: 'layer', rect=lambda *a: out.append(a[:4]), width=lambda: 1920.0, set_alpha=lambda a: None)
    colours = T(panel=T([0, 0, 0]), accent=1, text=2)
    def frame(dt=0.1): m.get('tick')(dt); out.clear(); m.get('draw')(draw, colours, 102.0); return list(out)
    return m, on, frame
long = ('x' * 23 + ' ') * 9 + 'x' * 24
one = lambda r: r[0] if isinstance(r, list) and r else r if r != [] else None
m, on, frame = world(); assert frame() == []
m.get('show')(long, T(title='Chapter 4')); m.get('show')(long, T(title='Chapter 4')); m.get('show')('two', None)
o = frame(); assert ' '.join(x[0] for x in o if x[1] in (20, 22)) == 'Chapter 4 ' + long and ('Chapter 4', 22) in o, o; n = len(m.asked); frame(); assert len(m.asked) == n > 0          # nothing cut, wrapped in the box
assert o[0][3] > 24 * 6 and o[0][0] + o[0][2] <= 1920 - 48
on['hidden'] = True
for _ in range(500): assert frame() == []
on['hidden'] = False; n = 0
while any(x[0] == 'x' * 23 + ' ' + 'x' * 23 or x[0] == 'x' * 23 for x in frame() if len(x) == 2): n += 1
assert 120 < n < 170, n                                                         # 5 s and more for more text; hiding took none of it
assert ('two', 20) in frame()                                                # the double one is gone, the next one comes
m, on, frame = world(); on['open'] = True
m.get('show')('first', None); m.get('show')(long, T(title='t'))
assert [one(m.get('foot')(n)) for n in (4, 4, 5, 4)] == [long, long, None, None]
# first drawn in a layer with wide letters: the lines are broken anew for the ones it is read in, and only then
m, on, frame = world(); wide = [1.6]; m.pen.set('measure', lambda s, size, face=None: (m.asked.append(s), len(s) * size * 0.5 * wide[0])[1]); m.pen.set('font_source', lambda: 100 * wide[0]); lines = lambda: [x[0] for x in frame() if len(x) == 2]
m.get('show')('The map is full. ' * 6, None); before = lines(); wide[0] = 1.0; after = lines(); assert len(after) < len(before) and all(len(x) * 10 <= 424 for x in after) and any(len(x) * 16 > 424 for x in after), (before, after)
many = lambda: sum(x != 'LEONIDA' for x in m.asked); n = many(); assert lines() == after and many() == n
# a small note under the text; in the open menu it follows in the same letters
m, on, frame = world(); m.get('show')('Update\nFixes.', T(title='1.6', small='Turn it off')); o = frame(); assert [x for x in o if len(x) == 2] == [('1.6', 22), ('Update', 20), ('Fixes.', 20), ('Turn it off', 16)], o
m, on, frame = world(); on['open'] = True; m.get('show')('Update', T(title='1.6', small='Turn it off')); assert one(m.get('foot')(1)) == 'Update\nTurn it off'; on['open'] = False; assert [x[0] for x in frame() if len(x) == 2] == ['1.6', 'Update', 'Turn it off']
# the version behind the logo; where it has no room, it is the first line; in the open menu it is text
B = dict(title='Leonida Collectibles', beside='Version 1.5.2 available', small='Off: there')
m, on, frame = world(); m.pen.set('measure', lambda s, size, face=None: len(s) * size * 0.45); m.get('show')('Fixes.', T(**B)); o = [x for x in frame() if len(x) == 2]; assert [x[0] for x in o] == ['LEONIDA', 'COLLECTIBLES', B['beside'], 'Fixes.', 'Off: there'] and 16 <= o[2][1] <= 20, o
m, on, frame = world(); m.get('show')('Fixes.', T(**B)); assert [x[0] for x in frame() if len(x) == 2] == ['LEONIDA', 'COLLECTIBLES', B['beside'], 'Fixes.', 'Off: there']
m, on, frame = world(); m.get('show')('', T(**B)); assert [x[0] for x in frame() if len(x) == 2] == ['LEONIDA', 'COLLECTIBLES', B['beside'], 'Off: there']
m, on, frame = world(); on['open'] = True; m.get('show')('Fixes.', T(**B)); assert one(m.get('foot')(1)) == 'Version 1.5.2 available\nFixes.\nOff: there'
# the five places: always whole on the screen, and never over the Progress Box
def box_at(where, box='off'):
    m, on, frame = world(); m.pen.set('height', lambda: 1080.0); m.get('show')('Fixes.', T(title='Chapter 4')); m.get('tick')(0.1); rects = []; m.pen.set('rect', lambda *a: rects.append(a[:4])); m.get('draw')(m.pen, T(panel=T([0, 0, 0]), accent=1, text=2), 102.0, where, box); return rects[0]
for where in ('top_right', 'top_left', 'top', 'bottom_right', 'bottom_left', None):
    for box in ('off', 'top_left', 'top', 'bottom_right'):
        x, y, w, h = box_at(where, box); assert 40 <= x and x + w <= 1880 and 40 <= y and y + h <= 1040, (where, box, x, y, w, h)
assert box_at('top_right')[:2] == box_at(None)[:2] and box_at('top_left')[0] < 60 and box_at('bottom_left')[1] > 500 and box_at('bottom_right')[0] > 1000 and box_at('top', 'top')[1] > box_at('top')[1] and box_at('bottom_right', 'bottom_right')[1] < box_at('bottom_right')[1]
print('ok   notice')

# pictures: said once when none can be drawn, never after one was there, nothing while there is no screen
def hint(draws, n=400, step=16.0, size=(1920.0, 1080.0)):
    m, _, _ = world(); IMAGE[0] = lambda *a: draws(); ui = T(viewport_size=lambda: list(size)); return [i for i in range(n) if one(m.get('no_pictures')(ui, i * step)) is True]
assert len(hint(lambda: False)) == 1 and hint(lambda: False)[0] * 16 >= 5000
assert hint(lambda: False, n=100, step=100.0) == [] and hint(lambda: True) == [] and hint(lambda: False, size=(0.0, 0.0)) == []
late = iter([False] * 200 + [True] + [False] * 900); assert hint(lambda: next(late), n=1000) == []
print('ok   pictures')
