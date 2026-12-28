"""VISE stops a script that takes more than 120000 steps (calls, returns, rounds of loops) in one tick. No part may come near. usage: test_steps.py"""
import re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from minilua import Steps
from test_story import world, T, one, vals
MOST = 30000   # one part of a tick; the rest of the mod runs in the same one
def steps(what, f):
    Steps.n = 0; f(); n = Steps.n; print(f'      {n:6d} {what}'); assert n <= MOST, (what, n); return n
def test_missables():   # as at the start of the game: no text was looked through yet
    from test_missables import World
    for story in (False, True):
        w = World(later=True); m, _ = world(story); w.set.set('story', story)
        w.m.get('use')(T(set=w.set, found=w.found, log=w.logs.append, task=lambda i: False, F=lambda f, *a: f, notify=lambda t, h: None, read=lambda b, q, o: 0, mask=m.get('mask')))
        steps(f'missables, first look, story {"on" if story else "off"}', w.m.get('look')); steps('  and again', w.m.get('look'))
def test_missions():
    m, _ = world(False); steps('story and tasks, look', m.get('look')); t = T()
    for c in vals(m.get('cats')): steps('  rows of ' + c.get('name'), lambda: m.get('rows')(c, 3, t))
def test_wide():
    from test_wide import Menu
    w = Menu(); worst = {}
    def go(what, *keys):
        for k in keys or (None,):
            if k: w.pressed.set(k, True); w.held.set(k, 0)
            Steps.n = 0; w.tick(); worst[what] = max(worst.get(what, 0), Steps.n); w.pressed.d.clear(); w.held.d.clear()
            Steps.n = 0; w.frame(); worst[what + ', drawn'] = max(worst.get(what + ', drawn', 0), Steps.n)
    for p in range(1, len(vals(w.pages)) + 1):
        w.shut(); w.page, w.line = p, 1; page = vals(w.pages)[p - 1]; go(page.get('name'))
        for i, l in enumerate(vals(page.get('lines')) if not page.get('first') else []):
            c = l.get('cat') and w.lists.get(l.get('cat'))
            if c and p < 9:
                w.line = i + 1; go(page.get('name')); w.filter = 3; w.open(c, l); go(l.get('name'), None, 'down', 'down', 'sets', 'sets'); w.shut()
    for k, n in sorted(worst.items(), key=lambda x: -x[1])[:12]: print(f'      {n:6d} {k}')
    assert max(worst.values()) <= MOST, worst
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f): f(); print('ok  ', n)
