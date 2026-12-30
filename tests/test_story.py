"""While story and tasks are hidden, no text gives a mission or a chapter away. usage: test_story.py"""
import re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_wide import Lua, base, LIB, T, load, vals, one
def world(on, done=()):
    m = load('leonidacollectibles_missions'); found = T()
    F = lambda f, *a: (re.sub(r'%d', lambda _: str(int(a[0])), f) if a else f)
    m.get('use')(T(found=found, read=lambda *a: 0, task=lambda c: False, set=T(story=on, titles=False), F=F)); return m, found
def texts():
    for f in ('cards1', 'cards2', 'cards3'):
        for i, t in re.findall(r'(?m)^([a-z]\S+) [+-](.*)$', (LIB / f'leonidacollectibles_{f}.luau').read_text(encoding='utf-8').replace('\\n', '\n')): yield i, t
SPOIL = re.compile(r"chapter \d|main story|main mission|side mission|secret mission|\bmissions?\b.{0,3}[A-Z]|the mission\b|in the final chapter|heist planning|finishing the story", re.I)
def test_entries():
    m, _ = world(False); n = 0; known = set()
    names = [r for f in ('story', 'tasks') for r in re.findall(r'\{ \d, "([^"]+)"', (LIB / f'leonidacollectibles_{f}.luau').read_text(encoding='utf-8')) if ' ' in r and r not in ('Ocean Beach', 'Island Dreams')]
    bad = []
    for i, t in texts():
        new = one(m.get('neutral')(i)); n += new is not None; known.add(i); t = new or t
        if SPOIL.search(t.replace('GTA V mission', '')) or any(x in t for x in names): bad.append((i, t))
    assert not bad, bad
    left = set(re.findall(r'^    \["([^"]+)"\]', (LIB / 'leonidacollectibles_neutral.luau').read_text(encoding='utf-8'), re.M)) - known; assert not left, left; print('     ', n, 'entries with a text of their own')
def test_mask():
    m, found = world(False); k = lambda t: one(m.get('mask')(t)); assert k('After Swamped: the sunken boat.') == 'After (hidden mission): the sunken boat.' and k('Sunset over Swamped') == 'Sunset over Swamped' and k('Before Coming Home, in Ocean Beach') == 'Before (hidden mission), in Ocean Beach'
    m, found = world(True); assert one(m.get('mask')('After Swamped.')).startswith('After Story mission ') and one(m.get('neutral')('k-9c1bf672')) is None
def test_missables():
    from test_missables import World
    w = World(later=True); m, _ = world(False); w.m.get('use')(T(set=w.set, found=w.found, log=w.logs.append, task=lambda i: False, F=lambda f, *a: re.sub(r'%[ds]', lambda m, i=iter(a): str(next(i)), f), notify=lambda t, h, s=None: w.said.append((h, t)), read=lambda b, q, o: 1 if b == 'highestmedal' and o in w.done else 0, mask=m.get('mask'), name=m.get('name')))
    before = [x[1] for x in w.lines()]; w.set.set('story', False); w.until('Building a Life'); said = w.go(200); after = [x[1] for x in w.lines()]
    story = [x[1] for x in w.story] + re.findall(r'\{ \d, "([^"]+)"', (LIB / 'leonidacollectibles_tasks.luau').read_text(encoding='utf-8')); names = [n for n in story if ' ' in n and n not in ('Ocean Beach', 'Island Dreams')]
    assert said and all(t.startswith('Something ') for _, t in said), said; assert after[1:] != before[1:]
    for c in range(1, 7): r = w.rows(c, 3); assert '#Missions' not in r and 'Get the Chop' not in r
    whole = lambda s: one(w.m.get('whole')(s)); n = [s for s in w.spots().values() if s.get('kind') != 'Mission']; bad = [(s.get('id'), whole(s)) for s in n if any(x in whole(s) or x in s.get('name') for x in names) or re.search(r'\b(After|Before|During|In) (' + '|'.join(re.escape(x) for x in story if ' ' not in x) + r')\b', whole(s))]; assert not bad, bad
    assert not [t for _, t in said if any(x in t for x in names)], said; print('     ', said[0])
def test_trophies():
    x = (LIB / 'leonidacollectibles_trophies.luau').read_text(encoding='utf-8'); x = x.replace(' :: { [string]: { number } }', '').replace(' :: { any }', '').replace('{ [string]: boolean }', 'any').replace('ALL: { any }', 'ALL')
    x = re.sub(r'(\w): (?:any|string|boolean|number)\??(?=[,)]| =)', r'\1', re.sub(r'\): (?:number|\{ number \})\n', ')\n', x)); x = re.sub(r'l\.value = if l\.money.*?\n.*?\n', '\n', x)   # as plain Lua
    g = base(); g['math'].set('clamp', lambda v, a, b: max(a, min(b, v))); t = one(Lua(g).run(x, 'trophies')); off = [True]; f = T(); t.get('use')(T(hidden=lambda: off[0], stat=lambda *a: None, found=f, cards=T(), overall=lambda: 1.0)); L = vals(t.get('page').get('lines')); real = {l.get('trophy'): (l.get('name'), l.get('hint')) for l in L}
    f.set('trophy:s01', True); t.get('read')(); assert sum(l.get('name') == 'Story trophy' for l in L) == 11 and not [l.get('hint') for l in L if re.search(r'chapter \d|Credit Check', l.get('hint')) and l.get('trophy') != 'trophy:s01']
    off[0] = False; t.get('read')(); assert real == {l.get('trophy'): (l.get('name'), l.get('hint')) for l in L}
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f): f(); print('ok  ', n)
