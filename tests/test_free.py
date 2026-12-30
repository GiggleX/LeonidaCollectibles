"""The kit asks for the game's font only once VISE's layer is up, or after a minute without one.
usage: python -X utf8 -I tests/test_free.py"""
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
src = (HERE.parent / 'scripts/lib/leonidacollectibles_free.luau').read_text(encoding='utf-8')
def world():
    st = T(); f = Lua(dict(math=T(huge=1e308), vise=T(log=lambda t: None))).run(src, 'free'); f = f[0] if isinstance(f, list) else f
    f.set('Draw', T(state=st)); return f, st
f, st = world()
for _ in range(50): f.get('tick')(0.1); assert st.get('look_asked') > 1e300
f.get('frame')(); f.get('tick')(0.1); assert st.get('look_asked') < -1e300
st.set('look_asked', 7.0); f.get('tick')(0.1); assert st.get('look_asked') == 7.0   # and then left alone
f, st = world()
for _ in range(700): f.get('tick')(0.1)
assert st.get('look_asked') < -1e300                                        # no layer at all: after a minute
wide = (HERE.parent / 'scripts/lib/leonidacollectibles_wide.luau').read_text(encoding='utf-8')
assert 'local function own_picture(name)\n    if LAYER.own or ' in wide   # the add-on can't draw the game's button pictures
print('ok   the font waits for the layer')
