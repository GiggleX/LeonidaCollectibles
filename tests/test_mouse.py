"""The mouse of the optional add-on in the wide menu, and its word about a newer release. python -I tests/test_mouse.py [folder for pictures]"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent)); sys.dont_write_bytecode = True
import test_wide as W
from test_wide import T, D, load, vals
N = 'leonida_collectibles:'

class Mouse:
    """A menu with the module, and what an add-on would do."""
    def __init__(s, **set_):
        s.sent, s.on, s.notes, s.knew, s.news = [], {}, [], [], []
        s.m = W.Menu(**set_); s.mod = load('leonidacollectibles_mouse')
        s.mod.get('use')(D(dict(events=T(on=lambda n, f: s.on.__setitem__(n, f), emit=lambda n, *a: s.sent.append(n[len(N):])), set=s.m.set, version='1.1.0', known=s.knew.append, notice=lambda v, news: (s.notes.append(v), s.news.append(news)))))
        s.m.wide.get('use')(D({**s.m.host, 'mouse': s.mod, 'row_to': lambda i: setattr(s.m, 'line', int(i))})); s.m.frame()
    def say(s, name, **p): s.on[N + name](D(p))
    def tick(s, x=None, y=None, buttons=0, wheel=0, moved=False, open_=True, dt=1 / 60):
        s.mod.get('tick')(dt, open_)
        if x is not None: s.say('pointer', x=x / 1920, y=y / 1080, buttons=float(buttons), wheel=float(wheel), moved=moved)
        s.m.pressed.d.clear(); keep = s.m.tick(); s.m.frame(); return keep
    def start(s): s.say('addon', version='1.0.0', protocol=1.0); s.tick(); s.tick(960, 540, moved=True); s.tick(960, 540); return s
    def click(s, x, y, button=1): s.tick(x, y, moved=True); s.tick(x, y, button); keep = s.tick(x, y); s.tick(x, y); return keep
    def zones(s):
        """Everything that can be clicked, found by moving over the whole picture."""
        out = {}
        for y in range(100, 990, 6):
            for x in range(150, 1770, 10):
                s.mod.set('x', x / 1920); s.mod.set('y', y / 1080); z = s.mod.get('on')()
                if isinstance(z, list) and z[0] is not None: out.setdefault((z[0], z[1], z[2]), (x, y))
        return out

def test_without():   # nobody answers: a question now and then, at most 12, and the menu is as it was
    s = Mouse(); plain = W.Menu(); plain.frame(); plain.press('down'); s.m.press('down')
    for _ in range(12000): s.mod.get('tick')(1 / 60, True)
    assert s.sent == ['hello'] * 12, s.sent
    a, b = ([(n, [v for v in x if not callable(v)]) for n, x in m.ops] for m in (s.m, plain)); assert len(a) == len(b), (len(a), len(b)); assert a == b, next(p for p in zip(a, b) if p[0] != p[1]); assert s.mod.get('n') == 0
    s.say('pointer', x=0.5, y=0.5, buttons=1.0, wheel=0.0, moved=True); assert not s.mod.get('live')
def test_check():   # the player asks for a newer version: one question at a time, one answer, and no answer is an answer too
    s = Mouse(); can = []; s.mod.get('use')  # what the add-on can do is told once
    s.start(); assert not s.mod.get('can_check'); s.say('addon', version='1.1.0', protocol=1.0, check_now=True); assert s.mod.get('can_check') is True
    got = []; ask = lambda: s.mod.get('check')(lambda *a: got.append(a)); ask(); ask(); assert s.sent.count('check_now') == 1 and not got
    s.say('checked', ok=True, version='9.0'); s.say('checked', ok=True, version='9.0'); assert got == [(True, '9.0', True)], got
    ask(); s.say('checked', ok=True, version='0.1'); assert got[-1] == (True, '0.1', False); ask(); s.say('checked', ok=True, version='x'); assert got[-1][0] is False; ask(); s.say('checked', ok=False); assert got[-1][0] is False
    n = len(got); ask()
    for _ in range(60 * 21): s.mod.get('tick')(1 / 60, False)
    assert len(got) == n + 1 and got[-1][0] is False
def test_another_protocol():
    s = Mouse(); s.say('addon', version='9', protocol=2.0); s.tick(); assert 'mouse_on' not in s.sent and not s.knew
def test_talk():
    s = Mouse().start(); assert s.knew == ['1.0.0'] and s.sent.count('updates_on') == 1 and s.sent.count('mouse_on') >= 3, s.sent
    s.tick(open_=False); assert s.sent[-1] == 'mouse_off' and not s.mod.get('live'); n = len(s.sent); [s.tick(open_=False) for _ in range(40)]; n, more = len(s.sent), len(s.sent) - n; assert 0 < more <= 10 and set(s.sent[-more:]) == {'mouse_off'}; s.tick(open_=False); assert len(s.sent) == n   # said a few times, then quiet
    s.m.set.set('updates', False); s.tick(open_=False); assert s.sent[-1] == 'updates_off'; s.m.set.set('updates', True); s.tick(open_=False); assert s.sent[-1] == 'updates_on'
    s.tick(); s.tick(9, 9, 1); s.tick(9, 9, 1); assert s.mod.get('live'); assert s.mod.get('take')()[0] is False, 'a button held since before is no click'
def test_keys_change():   # the mouse moves after the controller: the keyboard's keys show. A tremble does not count, and the controller has them back at once
    s = Mouse().start(); s.m.device = 'pad'; s.m.press('down'); s.mod.set('shown', False)
    for i in range(30): s.tick(960 + i % 3, 540 - i % 2, moved=True); assert s.m.device == 'pad'
    s.tick(1000, 540, moved=True); assert s.m.device == 'keyboard' and 'Arrows' in s.m.texts() or s.tick(1001, 540, moved=True) and 'Arrows' in s.m.texts(), s.m.texts()
    s.m.device = 'pad'; s.m.press('down'); s.tick(1001, 540); assert s.m.device == 'pad' and 'Arrows' not in s.m.texts(); s.click(300, 400); assert s.m.device == 'keyboard'
def test_it_stops():   # in the middle of a session: the pointer goes, the keys stay, and it may come back
    s = Mouse().start(); assert s.mod.get('shown'); s.say('pointer', x=0.5, y=0.5, buttons=1.0, wheel=-1200.0, moved=True)
    for _ in range(40): s.mod.get('tick')(1 / 60, True)
    assert not s.mod.get('live') and not s.mod.get('shown') and not one_of(s.mod.get('take')()); s.m.frame(); assert s.mod.get('n') == 0
    s.m.line = 1; s.m.at = 'line'; s.m.page = 2; s.m.press('down'); assert s.m.line == 2
    s.tick(960, 540, moved=True); assert s.mod.get('live')
def one_of(t): return any(bool(v) for v in t)
def test_nonsense():
    s = Mouse().start()
    for p in (dict(), dict(x='a', y=1.0), dict(x=float('nan'), y=0.5), dict(x=0.5)): s.say('pointer', **p)
    s.on[N + 'pointer'](None); s.on[N + 'addon']('x'); s.on[N + 'latest'](7.0); s.say('latest', version='1.2.0 <b>'); s.say('latest', version=3.0); s.say('latest', version='9' * 40)
    s.say('pointer', x=1e9, y=-1e9, buttons='q', wheel='q', moved=1.0); s.tick(); assert not s.notes and s.mod.get('x') == 1 and s.mod.get('y') == 0
def test_versions():
    new = load('leonidacollectibles_mouse').get('newer')
    for a, b, want in (('1.10.0', '1.9.0', True), ('1.1.0', '1.1.0', False), ('1.1', '1.1.0', False), ('1.0.9', '1.1.0', False), ('2', '1.9.9', True), ('1.1.1', '1.1', True)): assert W.one(new(a, b)) is want, (a, b)
    s = Mouse(); s.say('latest', version='1.1.0'); s.say('latest', version='1.0.0'); assert not s.notes
    s.say('latest', version='1.2.0'); s.say('latest', version='1.2.0'); assert s.notes == ['1.2.0']; s.say('latest', version='1.3.0'); assert s.notes == ['1.2.0', '1.3.0']
    s = Mouse(updates=False); s.say('latest', version='1.2.0'); assert not s.notes
def test_news():   # what is new comes from GitHub: short plain lines only, by language, and never in the way of the message
    def news(text, v='1.2.0'): s = Mouse(); s.say('latest', version=v, **({} if text is None else {'news': text})); assert s.notes == [v]; n = s.news[0]; return lambda k: n.get(k)
    n = news('\r\nen: Fixes crashes.\r\nde: Behebt Abst\u00fcrze.\r\n'); assert n('en') == 'Fixes crashes.' and n('de') == 'Behebt Abst\u00fcrze.' and n('es') is None
    assert news('\nen: a\x07b\n')('en') == 'ab' and news('\nen: ' + 'x' * 201 + '\n')('en') is None
    for bad in (None, 7.0, '', 'nothing', '\nen:\n'): assert news(bad)('en') is None, bad
def test_copy():   # a link: only with an add-on that can, one answer each, and silence is a no
    s = Mouse().start(); assert not s.mod.get('can_copy'); s.say('addon', version='1.1.0', protocol=1.0, copy_link=True); assert s.mod.get('can_copy') and s.knew == ['1.0.0']
    got = []; copy = lambda: s.mod.get('copy')('https://x.y/z', got.append); copy(); assert s.sent[-1] == 'copy_link' and not got; s.say('copied', ok=True); s.say('copied', ok=True); assert got == [True]
    copy(); s.say('copied', ok=False); assert got == [True, False]; copy(); [s.tick() for _ in range(150)]; assert got == [True, False, False]; s.say('copied', ok=True); assert len(got) == 3
def test_clicks():
    s = Mouse(watch_sets=False).start(); z = s.zones(); tab = next(v for k, v in z.items() if k[0] == 'tab' and k[1] == 3); s.click(*tab); assert s.m.page == 3, s.m.page
    z = s.zones(); s.click(*z[('line', 3, False)]); assert s.m.line == 3 and s.m.at == 'line'; [s.tick(5, 5) for _ in range(9)]
    z = s.zones(); assert ('entry', 2, False) in z, sorted(map(str, z)); s.click(*z[('entry', 2, False)]); assert s.m.at == 'spot' and s.m.spot == 2
    s.click(*s.zones()[('entry', 2, False)]); assert s.m.target is s.m.picked(), 'a second click on it does what Enter does'
    s.click(*s.zones()[('filter', 3, False)]); assert s.m.which() == 3
    s.click(700, 540, 2); assert s.m.at == 'line', 'right is back'; assert s.click(700, 540, 2) is not None
def test_wheel():
    s = Mouse(watch_sets=False).start(); s.click(*s.zones()[('tab', 3, False)]); s.click(*s.zones()[('line', 3, False)]); [s.tick(960, 700) for _ in range(9)]
    s.tick(960, 700, wheel=-120); assert s.m.at == 'spot' and s.m.spot == 1; s.tick(960, 700, wheel=-60); assert s.m.spot == 1; s.tick(960, 700, wheel=-60); assert s.m.spot > 1; at = s.m.spot
    s.tick(960, 700, wheel=120); assert s.m.spot < at; s.tick(600, 500, wheel=-120); assert s.m.at == 'line' and s.m.line == 3; s.tick(600, 500, wheel=-120); assert s.m.line == 4
def test_pointer():   # its tip is the point that clicks: at every size, also at the edge of an entry
    for w, h in ((1920, 1080), (1280, 720), (3440, 1440), (3840, 2160)):
        s = Mouse(w=w, h=h).start(); k = min(w / 1920, h / 1080); s.say('pointer', x=0.4, y=0.55, buttons=0.0, wheel=0.0, moved=True); s.m.frame()
        lines = [a for n, a in s.m.ops if n == 'draw_line']; assert len(lines) == 8, len(lines); white = [a for a in lines if a[4] == 1]
        assert len(white) == 4 and all(abs(a - b) < .01 for a, b in zip(white[0][:2], (0.4 * w, 0.55 * h))) and abs(white[0][3] - white[0][1] - 26 * k) < .01 and all(a[8] > 2 * b[8] and a[4] == 0 for a, b in zip(lines, white))
        assert min(a[0] for a in lines) == white[0][0] and min(a[1] for a in lines) == white[0][1], 'nothing of it is left of or above the tip'
def test_question():   # nothing under it can be clicked
    s = Mouse(watch_sets=False).start(); s.click(*s.zones()[('tab', 3, False)]); s.click(*s.zones()[('line', 3, False)]); [s.tick(5, 5) for _ in range(9)]; s.click(*s.zones()[('entry', 1, False)]); x = s.m.picked(); s.click(*s.zones()[('key', 'alt', False)])
    assert s.m.asking; z = s.zones(); assert {k[1] for k in z} == {'accept', 'back'}, z; s.click(*z[('key', 'back', False)]); assert not s.m.asking and not s.m.found.get(x.get('id'))
    s.click(*s.zones()[('key', 'alt', False)]); s.click(*s.zones()[('key', 'accept', False)]); assert s.m.found.get(x.get('id'))
def test_every_page():   # each place on every page, with a click on it: nothing breaks
    n = 0
    for p in range(1, W.Menu().pages.n() + 1):
        s = Mouse(teleport=True).start(); s.m.page = p; s.tick(5, 5); s.tick(5, 5)
        for key, at in list(s.zones().items()):
            s.m.page, s.m.asking = p, None; s.tick(5, 5); s.click(*at); s.tick(*at, wheel=-120); s.tick(*at, wheel=120); n += 1
    print('     places clicked:', n); assert n > 200
def test_settings():   # a switch turns with one click, another setting is picked, a choice is taken; the keybinds as before
    s = Mouse().start(); s.m.page = next(i for i, p in enumerate(vals(s.m.pages), 1) if p.get('name') == 'Settings'); s.tick(5, 5); s.tick(5, 5); z = s.zones(); assert len([k for k in z if k[0] == 'group']) == 8, z
    s.click(*z[('group', 2, False)]); z = s.zones(); assert not [k for k in z if k[0] == 'bind']; s.click(*z[('option', 2, False)]); assert s.m.set.get('meteorites') is True; s.click(*s.zones()[('option', 1, False)]); s.click(*s.zones()[('choice', 2, False)]); assert s.m.set.get('complete') is False; s.click(*s.zones()[('group', 1, False)]); z = s.zones(); s.click(*z[('option', 2, False)]); assert s.m.set.get('theme') == 'vice'; z = s.zones(); s.click(*z[('choice', 3, False)]); assert s.m.set.get('theme') == 'dusk'
    s.click(*s.zones()[('group', 7, False)]); z = s.zones()
    b = next(k for k in z if k[0] == 'bind' and k[1] == 2 and k[2] == 'key'); was = str(dict(s.m.set.d)); s.click(*z[b]); s.click(*z[b]); assert str(dict(s.m.set.d)) == was and s.m.binds.get('listen').get('on') is not None   # it waits for a key now, tests/test_listen.py has the rest
def test_gap():   # the game stood still, for its pause menu or another one: the mouse is given back and asked for anew
    s = Mouse().start(); n = len(s.sent); s.mod.get('tick')(4.0, True); assert s.sent[n] == 'mouse_off' and not s.mod.get('live') and not s.mod.get('shown'), s.sent[n:]
    s.tick(); assert 'mouse_on' in s.sent[n + 1:], s.sent[n:]; s.tick(960, 540, moved=True); assert s.mod.get('live')
def test_in_the_background():   # the game is not in front: no drawing, but the add-on still sends the pointer, so the narrow menu stays away
    s = Mouse(); layer = W.LAYERS[-1]; s.start(); on = lambda: W.one(s.m.wide.get('on')()) is True; layer.set('mine', True)
    def tick(): (on() and s.m.wide.get('show')()); s.m.wide.get('tick')(1 / 60); s.mod.get('tick')(1 / 60, on())   # as the main script does
    for _ in range(90): s.say('pointer', x=0.5, y=0.5, buttons=0.0, wheel=0.0, moved=False); tick(); assert on()
    s.m.frame(); assert on()
    seen = []
    for _ in range(150): tick(); seen.append(on())   # the add-on is gone: the narrow menu, once
    assert seen[-1] is False and sum(a != b for a, b in zip(seen, seen[1:])) == 1, seen
    s.m.frame(); assert on()   # something draws again
def pictures(to):
    for name, clicks in dict(mouse_lists=[('tab', 3), ('line', 3)], mouse_home=[]).items():
        s = Mouse().start()
        for k in clicks: s.click(*s.zones()[(*k, False)]); [s.tick(5, 5) for _ in range(9)]
        z = s.zones(); at = z.get(('entry', 5, False)) or z.get(('home', 2, 2)); s.tick(at[0] + 60, at[1] + 40, moved=True); s.tick(at[0] + 60, at[1] + 40); (Path(to) / f'{name}.html').write_text(s.m.page_html(name), encoding='utf-8')

if __name__ == '__main__':
    bad = 0
    for name, f in list(globals().items()):
        if name.startswith('test_') and callable(f):
            try: f(); print('ok  ', name)
            except Exception as e: bad += 1; print('FAIL', name, type(e).__name__, str(e)[:600])
    if len(sys.argv) > 1: pictures(sys.argv[1])
    sys.exit(bad > 0)
