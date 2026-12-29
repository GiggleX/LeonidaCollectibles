"""Who draws: VISE's own layer, or the mod's add-on. usage: python -X utf8 -I tests/test_layer.py"""
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); sys.dont_write_bytecode = True
from minilua import Lua, Table as T
src = (HERE.parent / 'scripts/lib/leonidacollectibles_layer.luau').read_text(encoding='utf-8')
class W:
    def __init__(s):
        s.now, s.addon, s.ready, s.out = 0.0, False, set(), []
        def measure(t, size, weight=0):
            if t == '@leonida_layer': return [7001.0 if s.addon else 90.0, 10.0]
            if t.startswith('@leonida_have|'): return [7001.0 if s.addon and t[14:] in s.ready else 0.0, 10.0]
            return [50.0, 10.0]
        ui = T(measure_text_px=measure, draw_text_px=lambda x, y, t, *a: s.out.append((t, x, y)), draw_image=lambda f, *a: (s.out.append(('image', f)), True)[1])
        g = dict(vise=T(ui=ui, perf=T(now_ms=lambda: s.now))); m = Lua(g).run(src, 'layer'); s.m = m[0] if isinstance(m, list) else m
    def go(s, addon, dt=16.0):
        s.addon = addon; s.now += dt; s.out = []; s.m.get('run')(lambda: s.out.append(s.m.get('image')('lib/a.png', 1.0, 2.0, 30.0, 40.0, 1, 1, 1, 0.5))); return s.out
flat = lambda r: r[0] if isinstance(r, list) else r
w = W(); o = w.go(False); assert o[0] == ('image', 'lib/a.png') and flat(o[1]) is True and not any('@' in str(x) for x in o), o   # no add-on: as always, no order as text
o = w.go(True); assert o[0][0] == '@leonida_begin' and flat(o[1]) is False and o[-1][0] == '@leonida_end' and len(o) == 3, o             # still loading
w.ready.add('lib/a.png'); o = w.go(True); assert [x[0] for x in o if isinstance(x, tuple)] == ['@leonida_begin', '@leonida_size', '@leonida_image|lib/a.png', '@leonida_end'], o
assert o[1][1:] == (30.0, 40.0) and o[2][1:] == (1.0, 2.0) and flat(o[3]) is True
assert w.go(False) == [] and w.m.get('mine') is True                      # VISE Menu's pass beside ours: nothing
assert w.go(False, 600.0)[0] == ('image', 'lib/a.png') and w.m.get('mine') is False   # the add-on went away: VISE's own again
print('ok   layer')
