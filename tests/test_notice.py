"""The mod's messages: whole text, time only while seen, at the foot of the open menu, never over a cutscene.
usage: python -X utf8 -I tests/test_notice.py"""
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
src = (HERE.parent / 'scripts/lib/leonidacollectibles_notice.luau').read_text(encoding='utf-8')
IMAGE = [None]   # what leonidacollectibles_layer's image() does
def world():
    on = dict(open=False, hidden=False); out = []
    def remove(t, i): 
        v = [t.get(k) for k in range(1, t.n() + 1)]; v.pop(int(i) - 1)
        n = len(v) + 1
        for k, x in enumerate(v): t.set(k + 1, x)
        t.set(n, None)
    def insert(t, x): t.set(t.n() + 1, x)
    g = dict(math=T(min=min, max=max), table=T(insert=insert, remove=remove), tostring=str, require=lambda n: T(image=lambda *a: IMAGE[0](*a)), ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)))
    m = Lua(g).run(src, 'notice'); m = m[0] if isinstance(m, list) else m
    m.set('open', lambda: on['open']); m.set('hidden', lambda: on['hidden'])
    def text(s, x, y, o):
        if not o.get('measure'): out.append((s, o.get('wrap')))
        return [100.0, 24.0 * (1 + len(s) // 45)]
    draw = T(text=text, rect=lambda *a: out.append(a[:4]), width=lambda: 1920.0, set_alpha=lambda a: None)
    colours = T(panel=T([0, 0, 0]), accent=1, text=2)
    def frame(dt=0.1): m.get('tick')(dt); out.clear(); m.get('draw')(draw, colours, 102.0); return list(out)
    return m, on, frame
long = 'x' * 240
one = lambda r: r[0] if isinstance(r, list) and r else r if r != [] else None
m, on, frame = world(); assert frame() == []
m.get('show')(long, T(title='Chapter 4')); m.get('show')(long, T(title='Chapter 4')); m.get('show')('two', None)
o = frame(); assert (long, 424.0) in o and ('Chapter 4', 424.0) in o, o          # nothing cut, wrapped in the box
assert o[0][3] > 24 * 6 and o[0][0] + o[0][2] <= 1920 - 48
on['hidden'] = True
for _ in range(500): assert frame() == []
on['hidden'] = False; n = 0
while any(x[0] == long for x in frame()): n += 1
assert 120 < n < 170, n                                                         # 5 s and more for more text; hiding took none of it
assert ('two', 424.0) in frame()                                                # the double one is gone, the next one comes
m, on, frame = world(); on['open'] = True
m.get('show')('first', None); m.get('show')(long, T(title='t'))
assert [one(m.get('foot')(n)) for n in (4, 4, 5, 4)] == [long, long, None, None]
print('ok   notice')

# pictures: said once when none can be drawn, never after one was there, nothing while there is no screen
def hint(draws, n=400, step=16.0, size=(1920.0, 1080.0)):
    m, _, _ = world(); IMAGE[0] = lambda *a: draws(); ui = T(viewport_size=lambda: list(size)); return [i for i in range(n) if one(m.get('no_pictures')(ui, i * step)) is True]
assert len(hint(lambda: False)) == 1 and hint(lambda: False)[0] * 16 >= 5000
assert hint(lambda: False, n=100, step=100.0) == [] and hint(lambda: True) == [] and hint(lambda: False, size=(0.0, 0.0)) == []
late = iter([False] * 200 + [True] + [False] * 900); assert hint(lambda: next(late), n=1000) == []
print('ok   pictures')
