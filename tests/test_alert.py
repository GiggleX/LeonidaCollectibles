"""The missables warning: both styles, what closes it, the picture cards it opens, and the setup page with its examples.
usage: python -X utf8 -I tests/test_alert.py [folder for pages to look at] [folder of the pictures]"""
import sys, traceback
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); sys.dont_write_bytecode = True
import test_wide as W
from test_wide import Menu, T, D, load, one, vals, settings, LIB, FONTS, PIC
from test_missables import World
W.OUT = Path(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1] != '--test' and __name__ == '__main__' else None
FIRST = {'x-lyle', 'x-merman'}
class Alert:
    def __init__(s, style='detailed', theme='vice', until='Don Gone', pad=False, story=True, layer=True, lang=lambda t: t, w=1920, h=1080, **set_):
        s.w = World(); s.w.until(until); m = s.m = Menu(theme_name=theme, w=w, h=h, warn_style=style, lang=lang, **set_); m.device = 'pad' if pad else 'keyboard'; mm = s.w.m; s.w.set.set('warn', 3); s.w.set.set('story', story); s.w.host.set('L', lang)
        s.w.play(); s.is_open, s.toggled, s.said, s.logs, s.hidden = False, 0, [], [], False; s.a = load('leonidacollectibles_alert'); set_all = m.set; set_all.set('warn', 3)
        def toggle(): s.toggled += 1; s.is_open = not s.is_open
        def pic(i): p = PIC.get(i or ''); return [f'leonidacollectibles_game/{p.split()[0]}.jpg', *map(float, p.split()[1:])] if p else None
        s.a.get('use')(T(missed=mm, set=set_all, L=lang, F=m.host['F'], fold=lambda x: x, log=s.logs.append, now=lambda: m.now, key=lambda: ['R3 + Down' if pad else 'F3', pad], hidden=lambda: s.hidden, open=lambda: s.is_open, toggle=toggle, say=s.said.append, picture=pic))
        for i in range(400):
            if mm.get('alert') is not None: break
            mm.get('warn')(0.5)
        s.w.said.clear(); s.a.set('may', True); s.pen = one(m.wide.get('kit').get('pen')()); s.layer = layer
        if not layer: s.pen = T(**{k: s.pen.get(k) for k in ('set_alpha', 'width', 'measure', 'text', 'rect', 'font_source')})
    def frame(s, n=1, dt=100.0):
        for _ in range(n): s.m.now += dt; s.m.ops = []; r = one(s.a.get('draw')(s.pen, s.m.host['C'], 'en', 102.0)); assert not s.m.clip
        return r
    def texts(s): return s.m.texts()
    def ids(s): return [x.get('id') for x in vals(s.w.m.get('alert').get('spots'))]
def check(a, bottom):   # nothing over the edge, no two texts on each other
    k = min(a.m.size[0] / 1920, a.m.size[1] / 1080); wide = 460 if a.m.set.get('warn_style') == 'compact' or not a.layer else 640; left, right = a.m.size[0] - (48 + wide) * k, a.m.size[0] - 48 * k; rows = []
    for n, o in a.m.ops:
        if n == 'draw_text_px':
            w = FONTS[int(o[8])].of(o[2], o[3]); x = o[0] - w * int(o[9]) / 2; assert x >= left - 1 and x + w <= right + 1 and 101 * k <= o[1] and o[1] + o[3] <= bottom * k + 2, (o[2], x, x + w, left, right, o[1], bottom); rows.append((x, o[1], w, o[3], o[2]))
        elif n in ('draw_rect', 'draw_rect_gradient'): assert o[0] >= left - 1 and o[0] + o[2] <= right + 1 and o[1] + o[3] <= bottom * k + 1, (n, o)
    for i, p in enumerate(rows):
        for q in rows[i + 1:]: assert q[1] >= p[1] + p[3] * .75 or p[1] >= q[1] + q[3] * .75 or q[0] >= p[0] + p[2] - 1 or p[0] >= q[0] + q[2] - 1, (p, q)
def test_all_fit():   # each warning of the story, both styles, keyboard and controller
    seen = 0; high = 0
    names = [m[1] for m in World().story]
    for style, pad in (('detailed', False), ('compact', True)):
        a = Alert(style, pad=pad); mm = a.w.m; gates = {}
        for s in vals(mm.get('spots')):
            if s.get('n') is not None: gates.setdefault(s.get('gate'), []).append(s)
        for g, spots in gates.items():
            for n in (0, 1, 3):
                for s in spots: s.set('far', n); s.set('inside', True)
                al = T(gate=g, name=names[int(g) - 1], rev=0, age=0, n=n, about=spots[0].get('about'), spots=T(spots)); mm.set('alert', al)
                for i in range(len(spots) if style == 'detailed' and n == 1 else 1): al.set('age', i * 8.0 + .1); b = a.frame(2); check(a, b); seen += 1; high = max(high, b - 102)
    print('     ', seen, 'warnings, the highest', round(high)); assert high < 860, high
def test_stays_and_follows():
    a = Alert(); ids = a.ids(); assert len(ids) > 1; a.frame(3); t = a.texts(); assert 'Closing soon' in t or 'Last chance' in t; assert 'Open in the menu' in t and 'hold' in t and 'Close' in t and 'F3' in t and 'Also closing:' in t, t
    for _ in range(3000): r = a.frame()
    assert r and a.w.m.get('alert') is not None   # five minutes later
    first = a.ids()[0]; a.w.found.set(first, True); a.w.play(); assert first not in a.ids() and a.frame()
    for i in a.ids(): a.w.found.set(i, True)
    a.w.play(); assert a.w.m.get('alert') is None and a.frame() is None and not a.m.ops
def test_each_in_turn():
    a = Alert(); n = len(a.ids()); a.frame(2); seen = []
    for _ in range(int(n * 8 / .1) + 5): a.frame(); s = one(a.a.get('about')()); s = s if s.get('id') not in seen[-1:] else None; s and seen.append(s.get('id'))
    assert seen[:n] == a.ids(), (seen, a.ids())
def test_rests():
    a = Alert(); assert a.frame(); a.a.set('may', False); assert a.frame() is None and not a.m.ops; a.frame(10); assert one(a.a.get('on')()) is False and not one(a.a.get('pressed')('key')); a.a.set('may', True); assert a.frame(); a.hidden = True; assert a.frame() is None
def test_calm():   # runs parts.calm out of the script: nothing in a mission, a cutscene, a black or a loading screen, and ten quiet seconds after it
    from source import whole; from minilua import Lua
    src = whole(HERE.parent / 'scripts').replace('\t', '    '); a = src.index('parts.calm_for = 0'); code = src[a:src.index('parts.story_age = 10', a)].replace('function parts.calm(): boolean', 'function parts.calm()').replace('(vise :: any)', 'vise')
    code = code.replace('parts.calm_for = if busy then 0 else parts.calm_for + 0.5', 'if busy then parts.calm_for = 0 else parts.calm_for = parts.calm_for + 0.5 end')
    for what in ('mission', 'ANIMSCENE::_IS_CUTSCENE_PLAYING', 'CAMERA::IS_SCREEN_FADED_OUT', 'DLC::GET_IS_LOADING_SCREEN_ACTIVE'):
        now, logs = set(), []
        def pcall(f, *x):
            r = f(*x); return [True, r[0] if isinstance(r, list) else r]
        parts = T(told_flag=False); Lua(dict(parts=parts, pcall=pcall, log=logs.append, type=lambda v: 'boolean' if isinstance(v, bool) else 'nil', tostring=str, ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)),
            vise=T(gameui=T(mission_flag=lambda: 'mission' in now), native=T(call=lambda n, sig: n in now)))).run(code, 'calm'); calm = lambda n: [one(parts.get('calm')()) for _ in range(n)]
        assert calm(20) == [False] * 19 + [True]; now.add(what); assert calm(200) == [False] * 200, what; now.clear(); assert calm(21) == [False] * 19 + [True] * 2, what; assert len(logs) == 1 and logs[0].endswith(('True', 'true')), logs
def test_short_and_long():   # a short press opens the menu, a long one closes the warning
    a = Alert(); a.frame(2); assert one(a.a.get('pressed')('key')) is True; [a.a.get('tick')(.1, True) for _ in range(3)]; assert a.toggled == 0; a.a.get('tick')(.1, False); assert a.toggled == 1 and a.w.m.get('alert') is not None and one(a.a.get('press')()) is None
    a.is_open = False; a.frame(2); a.a.get('pressed')('pad'); [a.a.get('tick')(.1, True) for _ in range(9)]; assert a.w.m.get('alert') is None and a.toggled == 1; a.a.get('tick')(.1, False); assert a.toggled == 1 and not one(a.a.get('pressed')('key'))
    a = Alert(); a.frame(2); a.is_open = True; a.a.get('pressed')('key'); [a.a.get('tick')(.1, True) for _ in range(9)]; assert a.said == ['Warning closed'] and a.w.m.get('alert') is None
def test_again_when_next():   # closed three missions before: comes back once more when the mission is next
    a = next(x for x in (Alert(until=u) for u in ('Building a Life', "Donnie's Drop", 'Slam Dunk', 'Checking Out')) if x.w.m.get('alert') and x.w.m.get('alert').get('n') > 0); g = a.w.m.get('alert').get('name'); a.w.m.get('unwarn')(); got = []
    for m in a.w.story:
        if m[1] == g: break
        if a.w.m.get('alert'): got.append((a.w.m.get('alert').get('name'), a.w.m.get('alert').get('n'))); a.w.m.get('unwarn')()
        a.w.play(m[1]); [a.w.m.get('warn')(.5) for _ in range(200)]
    last = a.w.m.get('alert'); got.append((last.get('name'), last.get('n'))) if last else None; assert (g, 0) in got, (g, got)
def test_seen_in_the_menu():   # the entry was open in the menu: the warning goes with the menu, and only then
    def visit(a, sec, s=None, cards=False): [a.a.get('look')(0.05, s, cards) for _ in range(round(sec / 0.05))]; was = a.w.m.get('alert') is not None; a.a.get('left')(); return was, a.w.m.get('alert') is not None
    a = Alert(); gate = a.w.m.get('alert').get('gate'); mine = vals(a.w.m.get('alert').get('spots')); other = next(x for x in vals(a.w.m.get('spots')) if x.get('gate') != gate)
    assert visit(a, 5) == visit(a, 5, other) == visit(a, 0.1, mine[0]) == (True, True)   # nothing of it, another one, passed by
    for _ in range(4): a.a.get('look')(0.1, mine[0], False); a.a.get('look')(0.1, other, False)
    a.a.get('left')(); assert a.w.m.get('alert') is not None   # only passed, again and again
    assert visit(a, 0.5, mine[-1]) == (True, False) and a.frame() is None
    for _ in range(400): a.w.m.get('warn')(0.5)
    b = a.w.m.get('alert'); assert b is None or b.get('gate') != gate or b.get('n') == 0   # not the same one again; another one still comes
    a = Alert('compact'); assert visit(a, 0.5, None, True) == (True, False)
    a = Alert(); [a.a.get('look')(0.05, vals(a.w.m.get('alert').get('spots'))[0], False) for _ in range(20)]; a.a.get('look')(0.05, None, False); a.a.get('left')(); assert a.w.m.get('alert') is None   # looked at, and then went on in the menu
    got = []; a = next(x for x in (Alert(until=u) for u in ('Building a Life', "Donnie's Drop", 'Slam Dunk', 'Checking Out')) if x.w.m.get('alert') and x.w.m.get('alert').get('n') > 0); g = a.w.m.get('alert').get('name'); visit(a, 0.5, vals(a.w.m.get('alert').get('spots'))[0])
    a.w.until(g); a.w.play()
    for _ in range(400):
        a.w.m.get('warn')(0.5)
        if a.w.m.get('alert'): got.append((a.w.m.get('alert').get('name'), a.w.m.get('alert').get('n'))); a.w.m.get('unwarn')()
    assert (g, 0) in got, (g, got)   # and once more when its mission is next
def test_hidden_story():
    names = {m[1] for m in World().story}; a = Alert(story=False); a.frame(2); t = ' '.join(a.texts()); assert 'Something close' in t and not any(n in t for n in names if ' ' in n), t
def test_simple():   # drawn straight into the game: few letters, no picture
    a = Alert(layer=False, pad=True); b = a.frame(2); t = a.texts(); assert sum(len(x.replace(' ', '')) for x in t) < 150 and not [n for n, _ in a.m.ops if n == 'draw_image']; check(a, b)
    a = Alert(); a.a.set('bare', True); b = a.frame(2); assert not [n for n, _ in a.m.ops if n == 'draw_image']; check(a, b)
def cards(a, look=True):   # the menu as the compact warning opens it
    m, mm = a.m, a.w.m; [m.host['missed'].set(k, mm.get(k)) for k in ('about', 'way', 'now', 'late', 'text', 'notes', 'steps', 'soon', 'alert', 'picture', 'kind')]; soon = mm.get('soon'); m.lists.set('x-soon', soon); m.open_ = True
    def fill(*_): mm.get('rows')(soon, 1, m.list); m.spot = max(2, m.spot)
    m.build = fill; m.host['build'] = fill; [s.set('dist', 0.0) for s in vals(mm.get('spots'))]; m.wide.get('use')(D(m.host)); m.press('tab_right', 'tab_right'); line = m.pages.get(m.page).get('lines').get(1); line.set('cat', 'x-soon'); m.open(soon, line); m.spot = 2; m.wide.get('to_entry')(look); m.tick(); m.press(); return m
def test_cards():
    a = Alert('compact'); a.frame(2); s, c = a.a.get('about')(); assert c is True; m = cards(a); t = m.texts(); m.inside(); assert 'Closing soon' in t and 'Hold: close the warning' in t and m.picked().get('name') in t, t
    f = load('leonidacollectibles_closing'); seen = set()
    for _ in range(m.list.n()): seen.add(m.spot); m.press('down'); m.inside(); assert m.wide.get('cards') is True and not m.picked().get('head')
    while True:
        at = m.spot; m.press('up'); m.inside(); seen.add(m.spot)
        if m.spot == at: break
    m.press('right'); assert m.spot != at or m.list.get(at + 1) is None or m.list.get(at + 1).get('head'); m.press('left'); m.press('accept'); assert m.log
    m.press('unwarn'); assert ('unwarn',) in m.log; m.press('left'); m.press('left'); assert m.wide.get('cards') is not True; m.inside()
class Setup:
    def __init__(s, how, now=None, theme='vice', pad=False, lang=lambda t: t, w=1920, h=1080, **set_):
        s.a = Alert(theme=theme, pad=pad, lang=lang, w=w, h=h, **set_); m = s.m = s.a.m; s.done, s.left = [], 0; s.s = load('leonidacollectibles_setup'); m.set.set('warn', 0) if how == 'first' else None; m.set.set('warn_style', 'detailed')
        def leave(): s.left += 1
        line = {x.get('id'): x for x in vals(settings())}; s.line = line; [m.set.set(i, line[i].get('start')) for i in ('story', 'say', 'meteorites', 'complete', 'hide_extras')]
        s.s.get('use')(T(set=m.set, settings=D(line), L=lang, F=m.host['F'], Input=m.host['Input'], alert=s.a.a, mouse=T(can_copy=True, copy=lambda t, f: (s.done.append(t), f(True))), say=m.wide.get('say'), leave=leave, now=lambda p: now, done=lambda o, mp, p: s.done.append((dict(o.d), mp and vals(mp), p))))
        m.host.update(setup=lambda: s.s if s.s.get('on') else None, setup_draw=lambda *x: s.s.get('draw')(*x)); m.wide.get('use')(D(m.host)); s.s.get('open')(how); m.tick(); m.press()
HUNDRED = ['card', 'book', 'bookswap', 'style', 'watch', 'flamingo', 'playlist', 'waink']
def test_setup():
    s = Setup('first'); m = s.m; t = m.texts(); m.inside(); assert {'100%', 'Completionist', 'Selected', 'Start playing', 'Skip for now', '3 missions', 'Detailed', 'fluxer.gg/SzqBWJoo', 'Count Meteorites'} <= set(t), t
    m.press('right', 'down', 'right', 'up', 'up', 'left'); assert not s.done; m.press('accept'); assert s.done == [({'warn': 5, 'warn_style': 'compact', 'complete': False, 'hide_extras': True}, HUNDRED, 'full')], s.done; assert s.s.get('on') is False
    s = Setup('first'); s.m.press('up', 'left', 'left', 'accept'); assert s.done[0][2] == 'all' and {'art', 'mural', 'clothes', 'unique', *HUNDRED} < set(s.done[0][1])
    s = Setup('first'); s.m.press('accept'); assert s.done == [({'warn': 3}, s.done[0][1], 'all')], s.done
    s = Setup('first'); s.m.press('right', 'back'); assert s.left == 1 and not s.done and s.m.set.get('warn') == 0
    s = Setup('news'); t = s.m.texts(); s.m.inside(); assert {"What's new", 'New', 'Keep my settings', 'Continue'} <= set(t), t; s.m.press('accept'); assert s.done == [({}, None, 'keep')]
    s = Setup('news'); s.m.press('up', 'up', 'accept'); assert s.done == [s.s.get('LINK')] and s.s.get('on') is True and 'Link copied' in s.m.texts(), (s.done, s.m.texts())
def test_setup_from_the_settings():
    s = Setup('again'); m = s.m; t = m.texts(); m.inside(); assert {'100%', 'Completionist', 'Save', 'Count Meteorites', 'Fluxer'} <= set(t) and not {'Selected', 'Preset'} & set(t), t
    m.press('accept'); assert s.done == [({}, None, 'keep')], s.done # nothing picked: nothing changes
    def cards(s): m = T(left=T(), right=T()); s.s.get('build')(m, lambda *a: None); o = m.get('setup'); return o.get('cursor'), o.get('preset'), o.get('preset_on')
    for pad in (False, True):
        for way in (('up',), ('down',) * 7):   # the cursor comes to the row from both sides: on 100%, and that alone picks nothing
            s = Setup('again', pad=pad); s.m.press(*way); assert cards(s) == (1, 0, True) and 'Selected' not in s.m.texts() and 'Select' in s.m.texts(), s.m.texts()
            s.m.press('down', 'accept'); assert s.done == [({}, None, 'keep')], s.done
        s = Setup('again', pad=pad); s.m.press('up', 'accept'); assert not s.done and cards(s) == (1, 1, True) and 'Selected' in s.m.texts(); s.m.press('accept'); assert s.done[0][1:] == (HUNDRED, 'full'), s.done
        s = Setup('again', pad=pad); s.m.press('up', 'right'); assert cards(s) == (2, 2, True); s.m.press('left'); assert cards(s) == (1, 1, True); s.m.press('right', 'accept'); assert s.done[0][2] == 'all', s.done
    for n in (1, 2):   # the one it is set to is there as picked, and saving it again changes nothing
        s = Setup('again', n); assert 'Selected' in s.m.texts() and cards(s) == (n, n, False); s.m.press('up'); assert cards(s) == (n, n, True); s.m.press('accept'); assert s.done == [({}, None, 'keep')], s.done
    s = Setup('again', 1); s.m.press('up', 'right', 'left', 'accept'); assert s.done == [({}, None, 'keep')], s.done
    s = Setup('again', 1); s.m.press('up', 'right', 'accept'); assert s.done[0][2] == 'all', s.done
    for how in ('first', 'news'): s = Setup(how, 1); assert cards(s)[1] == (2 if how == 'first' else 0)
def test_setup_fits():
    bottom = 0
    for how in ('first', 'news', 'again'):
        for theme, w, h, pad in (('vice', 1920, 1080, False), ('paper', 1280, 720, True)):
            s = Setup(how, None, theme, pad, w=w, h=h); high = 122 + 836 - 8 - 44
            for _ in range(8): s.m.press('down'); s.m.inside(); bottom = max(bottom, s.s.get('ends'), s.s.get('ends_right')); assert s.s.get('ends') < 906 and s.s.get('ends_right') < 906, (how, s.s.get('ends'), s.s.get('ends_right'))
    print('      lowest', round(bottom))
def show_pages():
    W.OUT.mkdir(exist_ok=True); [(W.OUT / f.name).write_bytes(f.read_bytes()) for f in LIB.glob('*.png')]
    for n, k in (('alert', {}), ('alert_paper', dict(theme='paper', pad=True, until='Swamped')), ('alert_small', dict(style='compact')), ('alert_small_pad', dict(style='compact', pad=True, theme='tide', until='Swamped')), ('alert_simple', dict(layer=False)), ('alert_steps', dict(until='Tourist Trap'))): a = Alert(**k); a.frame(12); a.m.wide.set('ready', True); a.m.wide.get('over')(lambda p, a=a: a.a.get('draw')(p if a.layer else a.pen, a.m.host['C'], 'en', 102.0)); a.m.frame(); a.m.page_html(n)
    m = cards(Alert('compact')); m.page_html('closing')
    for n, how, keys, k in (('setup', 'first', (), {}), ('setup_preset', 'first', ('up',), {}), ('setup_style', 'first', ('down',), dict(theme='tide')), ('setup_paper', 'first', ('down',) * 4, dict(theme='paper', pad=True)), ('setup_again', 'again', (), {}), ('setup_again_none', 'again', ('up',), dict(theme='paper')), ('setup_again_picked', 'again', ('up', 'right'), {}), ('setup_news', 'news', (), {}), ('setup_link', 'first', ('up', 'up', 'up'), {}), ('setup_link_paper', 'news', ('up', 'up'), dict(theme='paper'))): s = Setup(how, **k); s.m.press(*keys); s.m.page_html(n)
if __name__ == '__main__':
    if W.OUT: W.PICS = sys.argv[2]; show_pages(); sys.exit()
    if sys.argv[1:2] == ['--test']: globals()[sys.argv[2]](); sys.exit()
    bad = 0
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f):
            try: f(); print('ok  ', n)
            except Exception as e: bad += 1; print('FAIL', n, type(e).__name__, str(e)[-500:]); traceback.print_exc(limit=-2)
    sys.exit(bad > 0)
