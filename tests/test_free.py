"""The menu's writing without the game's limit: same place, nothing lost, nothing left behind, the old way when the layer fails.
usage: python -X utf8 -I tests/test_free.py"""
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
src = (HERE.parent / 'scripts/lib/leonidacollectibles_free.luau').read_text(encoding='utf-8')
def pcall(f, *a):
    try:
        r = f(*a); return [True] + (r if isinstance(r, list) else [r])
    except Exception as e: return [False, str(e)]
def world():
    out, sprites, on = [], [], dict(atlas=True, bad=False)
    st = T(backend='game', record=T(), count=5, skipped=False, width=1920.0, frames=0)
    def text(s, x, y, o=None):
        for i, ch in enumerate(s.replace(' ', '')):
            key = 'other' if ch == '#' else 'G'; st.set('count', st.get('count') + 1)
            if st.get('backend') == 'record':
                rec = st.get('record'); rec.set(rec.n() + 1, T([('glyph'), x + i * 10.0, y, 9.0, 12.0, 255.0, 0.0, 0.0, 1.0, key, 1, 0.1, 0.1, 0.2, 0.2, 0]))
            else: sprites.append(ch)
        return [len(s) * 10.0, 20.0]
    def atlas(*a):
        if on['bad']: raise RuntimeError('x')
        out.append(a); return on['atlas']
    def move(a, f, e, t, b): [b.set(int(t) + i, a.get(int(f) + i)) for i in range(int(e) - int(f) + 1)]; return b
    v = T(ui=T(draw_game_atlas=atlas, viewport_size=lambda: [3840.0, 2160.0]), gameui=T(game_atlas=lambda: T(key='G')), log=lambda t: None)
    def error(w): raise RuntimeError(w)
    g = dict(math=T(huge=1e308, min=min, max=max), vise=v, pcall=pcall, error=error, type=lambda x: 'table' if isinstance(x, T) else 'other', ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)), table=T(move=move))
    f = Lua(g).run(src, 'free'); f = f[0] if isinstance(f, list) else f
    f.set('Draw', T(state=st, text=text, font_source=lambda: 'game')); return f, st, out, sprites, on
def menu(f, *words):
    f.get('tick')(0.1); f.get('begin')(); r = [f.get('text')(w, 100.0, 50.0, None) for w in words]; f.get('finish')(); return r
one = lambda r: r[0] if isinstance(r, list) and r else r if r != [] else None
f, st, *_ = world()                                                         # the font is only asked for once the layer is up
for _ in range(50): f.get('tick')(0.1); assert st.get('look_asked') > 1e300
f.get('frame')(); f.get('tick')(0.1); assert st.get('look_asked') < -1e300
st.set('look_asked', 7.0); f.get('tick')(0.1); assert st.get('look_asked') == 7.0   # and then left alone
f, st, *_ = world()
for _ in range(700): f.get('tick')(0.1)
assert st.get('look_asked') < -1e300                                        # no layer at all: after a minute
assert [one(f.get('steady')('a', n)) for n in (30, 22, 28)] == [30, 22, 22] and one(f.get('steady')('b', 28)) == 28
f, st, out, sprites, on = world()
f.get('frame')(); assert out == []                                          # closed: nothing asked
menu(f, 'ab'); assert sprites == list('ab')                                 # the font is not there yet: the old way
f.get('frame')(); assert f.get('ready') is True; sprites.clear(); out.clear()
n = st.get('count'); assert menu(f, 'x' * 500, 'yz')[1] == [20.0, 20.0]; f.get('frame')()
assert sprites == [] and len(out) == 502 and st.get('count') == n and st.get('backend') == 'game' and out[1][:4] == (220.0, 100.0, 18.0, 24.0), out[1]
sprites.clear(); menu(f, 'a#'); assert sprites == ['a', '#']                # a letter of another font: the old way
menu(f, 'abc'); st.set('skipped', True); menu(f, 'abc'); out.clear(); f.get('frame')(); assert len(out) == 3; st.set('skipped', False)
f.get('tick')(0.1); f.get('tick')(0.1); out.clear(); f.get('frame')(); assert out == []   # closed again
menu(f, 'abc'); on['atlas'] = False; f.get('frame')(); sprites.clear(); menu(f, 'abc'); assert sprites == list('abc')
on['atlas'] = True; f.get('frame')(); on['bad'] = True; menu(f, 'abc'); assert pcall(f.get('frame'))[0] is False; sprites.clear(); menu(f, 'q'); assert sprites == ['q']
on['bad'] = False; f.get('frame')(); [menu(f, 'q') for _ in range(40)]; sprites.clear(); menu(f, 'q'); assert sprites == ['q']   # the layer went quiet
print('ok   free')
