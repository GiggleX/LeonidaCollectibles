"""The mod's own layer in place of VISE's ui_kit: who has the controls, the closing press, notices, typing, and VISE's drawing only when it is needed.
usage: python -X utf8 -I tests/test_ui.py"""
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); LIB = HERE.parent / 'scripts/lib'
from minilua import Lua, Table as T
from test_wide import base, vals, one
def pcall(f, *a):
    try: r = f(*a); return [True, *(r if isinstance(r, list) else [r])]
    except Exception as e: return [False, str(e)]
class World:
    def __init__(s):
        s.keys, s.hit, s.held, s.pressed, s.calls, s.loaded, s.on, s.sent, s.blocked, s.notes = set(), set(), set(), set(), [], [], {}, [], [0], []
        def poll(dt): s.pressed = s.down - s.held; s.held = set(s.down)
        s.down = set()
        inp = T(poll=poll, settle=lambda: (poll(0), setattr(s, 'pressed', set()))[0], pressed=lambda a: a in s.pressed, held=lambda a: a in s.held,
                use_game_controls=lambda r, b: setattr(s, 'readers', r), block_game=lambda: s.blocked.__setitem__(0, s.blocked[0] + 1))
        s.kit = T(state=T(look_asked=0), set_screen=lambda *a: None, begin_frame=lambda d: s.calls.append('begin'), end_frame=lambda: s.calls.append('end'), set_alpha=lambda a: None, clip=lambda c: None,
                  text=lambda *a: s.calls.append('text'), font_source=lambda: 'game')
        def require(n): s.loaded.append(n); return {'ui_kit_input': inp, 'ui_kit_draw': s.kit}[n]
        def call(name, sig, *a):
            if name == '0x6471F11FF69D8A77': return 'ped'
            if name == '0x6C660BB25792A0F9': return [1.0, 2.0, 3.0]
            return False
        G = base(); G['pcall'] = pcall; s.atlas = [None, 'building']
        G.update(require=require, tostring=lambda v=None: ('table: %x' % id(v)) if isinstance(v, T) else str(v), type=lambda v=None: 'table' if isinstance(v, T) else 'number' if isinstance(v, (int, float)) and not isinstance(v, bool) else 'string' if isinstance(v, str) else 'nil' if v is None else 'boolean' if isinstance(v, bool) else 'function')
        G['math'].set('clamp', lambda v, a, b: max(a, min(b, v))); G['string'].set('lower', str.lower); G['table'].set('clone', lambda t: T(**{}) if not t.d else (lambda n: (n.d.update(t.d), n)[1])(T())); G['table'].set('find', lambda t, v: next((i + 1 for i, x in enumerate(vals(t)) if x is v), None)); G['buffer'] = T(create=lambda n: {}, readi32=lambda b, i: 0)
        def listen(name, f): s.on[name] = f
        s.gameui = T(notice=lambda *a: (s.notes.append(a), 7)[1], game_atlas=lambda: s.atlas)
        G['vise'] = T(platform='pc', log=lambda t: None, input=T(is_down=lambda k: k in s.keys, just_pressed=lambda k: k in s.hit), events=T(on=listen, emit=lambda n, p: s.sent.append((n, p))),
                      native=T(available=lambda: True, call=call), gameui=s.gameui, ui=T(on_hud=lambda f: setattr(s, 'hud', f)))
        s.ui = one(Lua(G).run((LIB / 'leonidacollectibles_ui.luau').read_text(encoding='utf-8').replace('...', 'a1, a2, a3, a4'), 'ui'))
    def tick(s, dt=0.05): one(s.ui.get('tick')(dt))
    def f(s, name): return lambda *a: one(s.ui.get(name)(*a))
def menu(w):
    log = []; keep = [True]
    m = T(_opened=lambda self: log.append('open'), _closed=lambda self: log.append('close'), update=lambda self, d: (log.append('update'), keep[0])[1], draw=lambda self, top: log.append('draw')); return m, log, keep
def test_nothing_loaded():   # VISE's drawing stays away until something needs it, and then it is there in the same frame
    w = World(); w.tick(); assert w.loaded == ['ui_kit_input'] and w.ui.get('draw').get('font_source')()[0] == "mod's own"
    w.ui.get('draw').get('text')('x', 0, 0); assert w.loaded == ['ui_kit_input', 'ui_kit_draw'] and w.calls == ['begin', 'text']; w.tick(); assert w.calls == ['begin', 'text', 'begin', 'end'] and w.ui.get('draw').get('font_source')()[0] == 'game'
def test_controls():
    w = World(); m, log, keep = menu(w); w.tick(); assert not w.f('busy')() and w.blocked[0] == 0
    w.down = {'accept'}; w.f('toggle_open')(m); assert log == ['open'] and w.f('busy')() and w.sent[0][0] == 'vise.ui_kit.focus'
    w.tick(); assert log == ['open', 'update', 'draw'] and not w.pressed and w.blocked[0] == 1   # it does not see the press that opened it
    w.down = {'back'}; keep[0] = False; w.tick(); assert log[-1] == 'close' and not w.f('busy')(); b = w.blocked[0]
    w.tick(); w.tick(); assert w.blocked[0] == b + 2   # the closing button is still held: the game must not see it
    w.down = set(); w.tick(); n = w.blocked[0]; w.tick(); assert w.blocked[0] == n
    keep[0] = True; w.f('toggle_open')(m); w.f('toggle_open')(m); assert log[-2:] == ['open', 'close']
def test_other_mods():   # another mod's menu opens: ours closes; the names on the shared list
    w = World(); m, log, keep = menu(w); w.f('toggle_open')(m); own = w.sent[0][1]; w.on['vise.ui_kit.focus'](own); w.tick(); assert w.f('busy')()
    w.on['vise.ui_kit.focus'](T(owner='other')); w.tick(); assert not w.f('busy')() and log[-1] == 'close' and len(w.sent) == 1
    for p in (T(kind='add', owner='a', name='Two'), T(kind='add', owner='b', name='One'), T(kind='add', owner='a', name='Three')): w.on['vise.ui_kit.mods'](p)
    assert vals(w.f('mods')()) == ['One', 'Three', 'Two']; w.on['vise.ui_kit.mods'](T(kind='bye', owner='a')); assert vals(w.f('mods')()) == ['One']
def test_broken():   # an error closes the menu and stops nothing else
    w = World(); m, log, keep = menu(w); seen = []
    def boom(*a): raise Exception('x')
    w.f('hud')(boom); w.f('hud')(lambda d: seen.append(d)); m.set('update', boom); w.f('toggle_open')(m); w.tick(); assert not w.f('busy')() and seen; w.tick(); assert len(seen) == 2
def test_notice():
    w = World(); assert one(w.f('notify')('Text', T(title='Head'))) == 7 and w.notes[0][:3] == ('card', 'Head', 'Text'); w.f('notify')('Only'); assert w.notes[1][:3] == ('tip', '', 'Only')
    w.gameui.set('notice', None); w.f('notify')('x')
def test_player():
    w = World(); assert w.ui.get('hooks').get('player_pos') is None; w.tick(); assert w.ui.get('hooks').get('player_pos')() == [1.0, 2.0, 3.0] and w.readers.get('raw:LB') and w.readers.get('accept')()[0] is False
def test_font():   # asked once a second until it is there, and not before leonidacollectibles_free lets it
    w = World(); n = [0]
    def ask(): n[0] += 1; return w.atlas
    w.gameui.set('game_atlas', ask); st = w.ui.get('draw').get('state'); st.set('look_asked', 1e308); [w.tick(0.2) for _ in range(20)]; assert n[0] == 0
    st.set('look_asked', -1e308); [w.tick(0.2) for _ in range(10)]; assert 2 <= n[0] <= 3; w.atlas = T(fonts=T()); [w.tick(0.2) for _ in range(10)]; k = n[0]; [w.tick(0.2) for _ in range(20)]; assert n[0] == k
def test_typing():
    w = World(); got = []; w.keys = {'RETURN'}; kb = w.f('keyboard')(T(title='Search', value='', max=5, on_done=lambda v, *a: got.append(v), on_cancel=lambda *a: got.append('no'))); up = lambda dt=0.05: one(kb.get('update')(kb, dt))
    def key(k, *also): w.keys = {k, *also}; w.hit = {k}; r = up(); w.keys, w.hit = set(), set(); up(1); up(1); return r
    w.hit = {'RETURN'}; assert up() is True and not got   # the Enter that opened it
    w.keys, w.hit = set(), set(); up(1)
    for k in 'ABC': assert key(k) is True
    assert kb.get('value') == 'Abc'; key('SPACE'); key('D'); key('E'); assert kb.get('value') == 'Abc D'; key('BACK'); assert kb.get('value') == 'Abc '; key('E', 'SHIFT'); assert kb.get('value') == 'Abc E'
    r = key('RETURN'); assert r is False and got[0] == 'Abc E', (r, got); assert key('ESCAPE') is False and got[-1] == 'no'
    kb = w.f('keyboard')(T(value='', max=24, on_done=lambda v, *a: got.append(v), on_cancel=lambda *a: None)); up()   # letters with a controller
    def pad(a): w.pressed = {a}; r = one(kb.get('update')(kb, 0.05)); w.pressed = set(); return r
    pad('accept'); pad('right'); pad('accept'); assert kb.get('value') == 'Qw'; pad('alt'); assert kb.get('value') == 'Q'; pad('up'); assert kb.get('row') == 1; pad('up'); assert kb.get('row') == 5
    ids = [k.get('id') for k in vals(kb.get('rows').get(5))]; assert ids == ['shift', 'space', 'delete', 'done'] and ids[int(kb.get('col')) - 1] == 'shift'; [pad('right') for _ in range(3)]; assert pad('accept') is False and got[-1] == 'Q'; assert pad('extra') is False
if __name__ == '__main__':
    bad = 0
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f):
            try: f(); print('ok  ', n)
            except Exception as e: import traceback; bad = 1; print('FAIL', n, repr(e)[:300], traceback.format_exc()[-500:])
    sys.exit(bad)
