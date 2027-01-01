"""The setup page with the mouse: the real zones and the real mouse module. python -X utf8 -I tests/test_setup.py"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent)); sys.dont_write_bytecode = True
from test_alert import Setup
from test_wide import T, D, load, vals
N = 'leonida_collectibles:'

class Clicked(Setup):
    def __init__(s, how):
        super().__init__(how); s.on, s.zones = {}, {}; mod = s.mod = load('leonidacollectibles_mouse')
        mod.get('use')(D(dict(events=T(on=lambda n, f: s.on.__setitem__(n, f), emit=lambda *a: None), set=s.m.set, version='1.1.0', known=lambda v: None, notice=lambda *a: None)))
        zone = mod.get('zone')
        def note(what, x, y, w, h, one=None, two=None): s.zones[what, one, two] = (x, y, w, h); return zone(what, x, y, w, h, one, two)
        mod.set('zone', note); s.m.wide.get('use')(D({**s.m.host, 'mouse': mod}))
        s.say('addon', version='1.0.0', protocol=1.0); s.tick(960, 540, moved=True); s.tick(960, 540)
    def say(s, name, **p): s.on[N + name](D(p))
    def tick(s, x, y, buttons=0, moved=False):
        s.mod.get('tick')(1 / 60, True); s.say('pointer', x=x / 1920, y=y / 1080, buttons=float(buttons), wheel=0.0, moved=moved)
        s.m.pressed.d.clear(); s.m.tick(); s.zones.clear(); s.m.frame()
    def click(s, zone, dx):   # dx: how far from its left edge, in the menu's own units
        x, y, w, h = s.zones[zone]; s.tick(x + dx, y + h / 2, moved=True); s.tick(x + dx, y + h / 2, 1); s.tick(x + dx, y + h / 2)
    def page(s): m = T(left=T(), right=T()); s.s.get('build')(m, lambda *a: None); return m.get('setup')
    def values(s): return {r.get('id'): r.get('value') for r in vals(s.page().get('rows'))}
    def picked(s): return [r.get('id') for r in vals(s.page().get('rows')) if r.get('on')]

def rows(how):   # every row with a value, and its number on the page
    return [(r.get('id'), r.get('nth')) for r in vals(Clicked(how).page().get('rows')) if r.get('id') != 'link']
def test_click_on_a_row():   # beside the arrows: the first click picks the row, the next one changes its value. It was an error in 1.5.0 and 1.5.1
    for how in ('first', 'news', 'again'):
        found = rows(how); assert len(found) >= 4, found
        for id_, n in found:
            s = Clicked(how); was = s.values()
            if s.picked() != [id_]: s.click(('setup', n, None), 60); assert s.picked() == [id_] and s.values() == was, (how, id_, s.values())
            s.click(('setup', n, None), 60); now = s.values(); assert s.picked() == [id_] and now[id_] != was[id_] and {k: v for k, v in now.items() if k != id_} == {k: v for k, v in was.items() if k != id_}, (how, id_, was, now)
            assert s.s.get('on') is True and not s.done and s.left == 0
def test_click_on_an_arrow():   # one click picks the row and changes it, there and back
    for how in ('first', 'news', 'again'):
        for id_, n in rows(how):
            s = Clicked(how); was = s.values(); s.click(('setup', n, 1), 19); assert s.picked() == [id_] and s.values()[id_] != was[id_], (how, id_)
            s.click(('setup', n, -1), 19); assert s.values() == was, (how, id_)
def test_the_button():
    for how in ('first', 'news', 'again'): s = Clicked(how); s.click(('setup', s.page().get('go_at'), None), 60); assert s.s.get('on') is False and len(s.done) == 1, (how, s.done)

if __name__ == '__main__':
    bad = 0
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f):
            try: f(); print('ok  ', n)
            except Exception as e: bad += 1; print('FAIL', n, type(e).__name__, str(e)[-500:])
    sys.exit(bad > 0)
