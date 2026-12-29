"""Any key or button for a shortcut, and the player's file for them. usage: python -X utf8 -I tests/test_listen.py"""
import re, sys
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from source import whole
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); sys.argv = sys.argv[:1]
from test_wide import T, load, one, vals, D
class World:
    def __init__(w):
        w.k, w.p, w.set, w.said = set(), set(), {}, []; w.b = load('leonidacollectibles_binds'); w.l = w.b.get('listen'); L = lambda t: t
        w.l.get('use')(T(key=lambda n: n in w.k, pad=lambda n: n in w.p, L=L, F=lambda f, *a: f % tuple(a), say=w.said.append, pick=w.set.__setitem__, name=lambda i, v: one(w.l.get('label')(i, v))))
    def start(w, id_, menu=False): w.set, w.said = {}, []; w.said = []; w.l.get('use')(T(key=lambda n: n in w.k, pad=lambda n: n in w.p, L=lambda t: t, F=lambda f, *a: f % tuple(a), say=w.said.append, pick=w.set.__setitem__, name=lambda i, v: one(w.l.get('label')(i, v)))); w.l.get('start')(id_, menu)
    def go(w, k=(), p=(), n=2):
        w.k, w.p = set(k), set(p); [w.l.get('tick')(0.05) for _ in range(n)]
    def tap(w, k=(), p=()): w.go(k, p); w.go()
    on = property(lambda w: w.l.get('on') is not None)
def test_keys():
    w = World(); w.start('mark_key'); w.go(['RETURN']); assert w.on and not w.set; w.go(); w.go(['K']); assert w.on; w.go(); assert w.set == {'mark_key': 'K'} and not w.on   # Enter opened it: that is no key yet
    for name, label in (('F7', 'F7'), ('PAGEUP', 'Page Up'), ('NUMPAD5', 'Num 5'), ('GRAVE', '`'), ('BACKSLASH', '\\'), ('EQUALS', '='), ('MOUSE4', 'Mouse 4'), ('LSHIFT', 'Left Shift'), ('UP', 'Up')):
        w.start('mark_key'); w.go(); w.tap([name]); assert w.set == {'mark_key': name}, name; assert one(w.l.get('label')('mark_key', name)) == label
    w.start('mark_key'); w.go(); w.tap(['BACK']); assert not w.on and not w.set and w.said; w.start('mark_key'); w.go(); w.tap(['DELETE']); assert w.set == {'mark_key': 'off'}
    w.start('alt_key', True); w.go(); w.tap(['UP']); assert w.on and not w.set and 'menu needs' in w.said[0]; w.tap(['Z']); assert w.set == {'alt_key': 'Z'}
    w.start('mark_key'); w.go(); w.tap(['F4']); assert w.on and not w.set; w.go(n=250); assert not w.on and not w.set   # nothing pressed: it ends
def test_menu_key():   # twice, or the old one stays
    w = World(); w.start('key'); w.go(); w.tap(['F7']); assert w.on and not w.set and 'F7' in one(w.l.get('prompt')()); w.tap(['F7']); assert w.set == {'key': 'F7'}
    w.start('key'); w.go(); w.tap(['F7']); w.tap(['F12']); assert not w.set and not w.on; w.start('key'); w.go(); w.tap(['F7']); w.go(n=250); assert not w.set and not w.on
    w.start('key'); w.go(); w.tap(['DELETE']); assert not w.set; w.start('key'); w.go(); w.tap(['RETURN']); assert not w.set
    w.start('pad'); w.go(); w.go(p=['LT']); w.go(p=['LT', 'X']); w.go(p=['X']); w.go(); assert w.on and not w.set; w.go(p=['LT']); w.go(p=['LT', 'X']); w.go(); assert w.set == {'pad': 'LT + X'}
def test_vodka():   # the launcher's own keys: not by pressing, not from the file, not as saved before
    w = World()
    for n in ('F5', 'F6', 'F8', 'F9', 'F10', 'F11'):
        for i in ('key', 'mark_key'): w.start(i); w.go(); w.tap([n]); assert w.on and not w.set and 'VODKA' in w.said[0], (n, i); assert w.l.get('read')(i, n, False)[0] is None
    r = w.l.get('file')(True, D(dict(open_menu='F6')), one(w.b.get('names')()), None, w.b.get('in_menu')); assert not vals(r[0]) and vals(w.l.get('trouble')) == ['open_menu = "F6" (VODKA)']
    s = whole(HERE.parent / 'scripts'); assert not re.search(r'\{ "F(5|6|8|9|10|11)", "F', s)
def test_buttons():
    w = World()
    def pick(id_, *seq):
        w.start(id_); w.go(p=['A']); w.go(); [w.go(p=s) for s in seq]; w.go(); return w.set.get(id_, 'none')
    assert pick('map_pad', ['Y']) is True and pick('map_pad', ['LT']) == 'LT' and pick('map_pad', ['LB']) is False and pick('map_pad', ['A']) == 'none' and w.on; assert pick('map_pad', ['B']) == 'none' and not w.on
    assert pick('near_pad', ['RS'], ['RS', 'Down']) == 'down' and pick('near_pad', ['LS'], ['LS', 'RS']) == 'sticks' and pick('near_pad', ['LB'], ['LB', 'X']) == 'LB + X' and pick('near_pad', ['LB'], ['LB', 'RB']) == 'none' and pick('near_pad', ['X']) == 'none' and w.on and pick('near_pad', ['LT'], ['LT', 'B']) == 'LT + B'
    assert pick('icons_pad', ['View']) == 'View' and pick('icons_pad', ['LS', 'RS']) == 'sticks' and pick('icons_pad', ['LB']) == 'off'
    lab = lambda i, v: one(w.l.get('label')(i, v)); assert lab('pad', 'LT + X') == 'LT + X' and lab('pad', 'RS + LT') == 'R3 + LT' and lab('map_pad', 'LS') == 'LS'
    same = lambda a, b: one(w.l.get('same')(a, b)); assert same('X', 'LT + X') and same('X + LT', 'LT + X') and same('sticks', 'LS') and same(True, 'Y') and not same('LT + X', 'LT + Y') and not same('down', 'up') and not same('off', 'off + X')
def test_file():
    w = World(); names = one(w.b.get('names')()); menu = w.b.get('in_menu'); f = lambda seen=None, ok=True, **k: [dict(x.d) if x else x for x in w.l.get('file')(ok, D(k), names, D(seen) if seen is not None else None, menu)]
    bad = lambda: vals(w.l.get('trouble'))
    new, now = f(open_menu='f7', tick_button='l2', open_menu_button='LT+X', nearest_button='R3 + Down', collectibles='off', teleport='page up', menu_mark='Enter'); assert new == now == dict(key='F7', map_pad='LT', pad='LT + X', near_pad='down', icons_key='off', tele_key='PAGEUP') and bad() == ['menu_mark = "Enter"'], (new, bad())
    new, again = f(seen=now, open_menu='F7', tick_button='LT'); assert new == {} and again == dict(key='F7', map_pad='LT')   # said that before: the menu's own choice stays
    new, _ = f(seen=now, open_menu='F12'); assert new == dict(key='F12')
    assert f()[0] == {} and not bad(); assert f(open_menu='off', nope='X', tick=5.0)[0] == {} and len(bad()) == 3
    r = w.l.get('file')(False, 'module leonidacollectibles_keys not found', names, None, menu); assert not bad() and not vals(r[0]); r = w.l.get('file')(False, 'lib/leonidacollectibles_keys.luau:12: Expected }', names, D(now), menu); assert bad() == ['line 12'] and r[1].get('key') == 'F7'
def test_template():   # every line of the file that comes with the mod can be used, and says what the mod starts with
    text = (HERE.parent / 'installer/leonidacollectibles_keys.luau').read_text(encoding='utf-8'); w = World(); names = one(w.b.get('names')()); lines = dict(re.findall(r'(?m)^    -- (\w+) = "([^"]+)",', text)); assert set(lines) == set(names.d), set(lines) ^ set(names.d)
    now = w.l.get('file')(True, D(lines), names, None, w.b.get('in_menu'))[1].d; assert not vals(w.l.get('trouble')) and '\nreturn {\n' in text
    start = {}; s = whole(HERE.parent / 'scripts'); [start.__setitem__(i, v.strip('"')) for i, v in re.findall(r'id = "(\w+)", name = "[^"]+", start = ("[^"]*"|true)', s)]; L = T(); L.set(1, T(id='icons_pad')); w.b.get('add')(L); [start.__setitem__(x.get('id'), x.get('start')) for x in vals(L) if x.get('start')]
    assert all(('true' if v is True else v) == start[i] for i, v in now.items()), {i: (v, start[i]) for i, v in now.items() if ('true' if v is True else v) != start[i]}
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_'): f(); print('ok  ', n)
