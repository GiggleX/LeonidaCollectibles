"""The missables: the data file, what closes when, the warnings and the rows of the page.
usage: python -X utf8 -I tests/test_missables.py"""
import re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T, show
LIB = HERE.parent / 'scripts/lib'
def one(r): return r[0] if isinstance(r, list) else r
def joaat(s):
    h = 0
    for c in s.lower().encode(): h = (h + c) & 0xffffffff; h = (h + (h << 10)) & 0xffffffff; h ^= h >> 6
    h = (h + (h << 3)) & 0xffffffff; h ^= h >> 11; return (h + (h << 15)) & 0xffffffff
class World:
    def __init__(w, done=(), warn=3, later=False, data=None):
        from functools import cmp_to_key
        def insert(t, *a): t.set(t.n() + 1, a[-1])
        def sort(t, f):
            v = [t.d[i + 1] for i in range(t.n())]; v.sort(key=cmp_to_key(lambda a, b: -1 if one(f(a, b)) else 1 if one(f(b, a)) else 0)); [t.set(i + 1, x) for i, x in enumerate(v)]
        g = dict(ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)), pairs=lambda t: iter([[k, v] for k, v in list(t.d.items())]), tostring=show,
            type=lambda v: 'nil' if v is None else 'boolean' if isinstance(v, bool) else 'number' if isinstance(v, (int, float)) else 'string' if isinstance(v, str) else 'table',
            table=T(insert=insert, sort=sort, clear=lambda t: t.d.clear(), concat=lambda t, s='': s.join(show(t.d[i + 1]) for i in range(t.n()))), math=T(max=max, min=min))
        src = {n: (LIB / (n + '.luau')).read_text(encoding='utf-8') for n in ('completionist_story', 'completionist_missables', 'completionist_missed')}
        src['completionist_missed'] = re.sub(r'(\w+): (?:any|number|string)(?=[,)])', r'\1', re.sub(r'\): (?:string|number|boolean)\n', ')\n', src['completionist_missed'])).replace('local host: any', 'local host')
        if data: src['completionist_missables'] = data(src['completionist_missables'])
        g['require'] = lambda n: one(Lua(g).run(src[n], n)); w.story = [[m.get(1), m.get(2)] + [m.get(k) for k in range(3, m.n() + 1)] for m in (g['require']('completionist_story').get(i) for i in range(1, 93))]
        w.done = set(); w.tasks = set(); w.other = {}; w.said = []; w.logs = []; w.found = T(); w.set = T(warn=warn, later=later); w.m = g['require']('completionist_missed')
        def read(b, q, o):
            if b == 'highestmedal': return 1 if o in w.done else 0
            return w.other.get((b, q, o), 0)
        w.m.get('use')(T(set=w.set, found=w.found, log=w.logs.append, task=lambda i: i in w.tasks, notify=lambda t, h: w.said.append((h, t)), read=read)); w.play(*done)
    def play(w, *names): [w.done.update(m[2:]) for m in w.story if m[1] in names]; w.m.get('look')()
    def until(w, name): w.play(*[m[1] for m in w.story[:[m[1] for m in w.story].index(name)]])
    def go(w, sec=60): [w.m.get('warn')(0.5) for _ in range(sec * 2)]; s, w.said = w.said, []; return s
    def spots(w): t = w.m.get('spots'); return {t.get(i).get('id'): t.get(i) for i in range(1, t.n() + 1)}
    def lines(w): t = w.m.get('page').get('lines'); return [(t.get(i).get('name'), t.get(i).get('value'), t.get(i).get('cat')) for i in range(1, t.n() + 1)]
    def rows(w, c, view=1):
        l = T(); w.m.get('rows')(w.m.get('cats').get(c), view, l); return [('#' if l.get(i).get('head') else '') + l.get(i).get('name') for i in range(1, l.n() + 1)]
def test_data():
    w = World(); t = w.m.get('trouble'); assert t.n() == 0, [t.get(i) for i in range(1, t.n() + 1)]; assert len(w.spots()) == 94
    known = set()
    for f in LIB.glob('completionist_*.luau'):
        if 'missa' not in f.name: known |= set(re.findall(r'^\s*\{ "([^"]+)"', f.read_text(encoding='utf-8'), re.M))
    items = [s.get('item') for s in w.spots().values() if s.get('item')]; assert len(items) > 25; assert not [i for i in items if i not in known]
def test_story(): c = [m[0] for m in World().story]; assert len(c) == 92 and c == sorted(c) and c[0] == 1 and c[-1] == 5
def test_side_jobs():
    w = World(); s = w.spots(); have = lambda i: w.found.get(i) is True
    assert not have('x-groceries'); w.tasks |= {0x30d513e9, 0x64957eea}; w.play()
    assert have('x-groceries') and have('x-necklace') and not have('x-flowers') and not have('x-chop')
    w.done |= {0x5c00d590, 0xae78970f}; w.play(); assert not have('x-halifax')   # two of three parts
    w.done.add(0xf17f1279); w.play(); assert have('x-halifax')
def test_note_fits():
    w = World(); seen = 0
    for step in (None, 'The End of the Road'):
        if step: w.until(step)
        for i, s in w.spots().items(): seen = max(seen, len(s.get('note'))); assert len(s.get('note')) <= 200, (i, len(s.get('note')), s.get('note'))
    print('     longest text', seen)
def test_nothing_read(): w = World(); assert w.go() == [] and w.m.get('known') is False
def test_warns_early_and_last():
    w = World(); w.until('Building a Life'); s = [x for x in w.go() if 'Swamped' in x[1]]; assert len(s) == 1 and s[0][0] == 'Closing soon' and '2 missions away' in s[0][1], s
    assert w.go() == []; w.play('Building a Life'); assert not [x for x in w.go() if 'Swamped' in x[1]]; w.play('Day Release'); s = [x for x in w.go() if 'Swamped' in x[1]]; assert len(s) == 1 and s[0][0] == 'Last chance', s
    w.play('Swamped'); assert not [x for x in w.go() if x[1].startswith('Swamped')]; assert w.spots()['x-clockout'].get('state') == 'closed'
def test_off(): w = World(warn=0); w.until('Swamped'); assert w.go() == []
def test_ticked_is_silent():
    w = World(); w.until('Swamped'); [w.found.set(i, True) for i in ('x-clockin', 'x-clockout', 'x-bell')]; w.play(); assert not [x for x in w.go() if x[1].startswith('Swamped')]
def test_late_start_no_flood(): w = World(); w.until('The End of the Road'); assert w.go() == []; assert w.m.get('soon').get('spots').n() == 0
def test_later_mission_done_first():
    w = World(); w.until('Dubious Provenance'); w.play('Hidden Charges'); assert w.spots()['x-skull'].get('far') == 1
def test_auto():
    w = World(); w.until('Clear Skies'); w.found.set('k-d6587a06', True); w.done.add(0xd4f31cf4); w.other[('numconsumed', 0x24ef3d35, 'charjason')] = 1; w.play()
    assert [i for i in w.spots() if w.found.get(i)] == ['x-flush', 'x-strawberry', 'x-donniegun']
def test_side_mission_closes(): w = World(); w.until('Slam Dunk'); assert w.spots()['x-clive'].get('state') == 'open'; w.done.add(0xc14e510a); w.play(); assert w.spots()['x-clive'].get('state') == 'closed'
def test_page():
    w = World(); w.until('Overnight Charges'); l = w.lines(); assert [x[0] for x in l] == ['Closing Soon'] + ['Chapter %d' % i for i in range(1, 6)] + ['Any Chapter']
    assert [x[1] for x in l[3:6]] == ['hidden'] * 3 and l[1][2] == 'x-1' and l[3][2] is None, l
    r = w.rows(6); assert r[0] == '#Missions' or r[0] == '#Stat Upgrades'; assert 'UFO Abduction' in r and 'Beast Chino' not in r
    a = World(later=True); a.until('Overnight Charges'); assert 'Beast Chino' in a.rows(6) and all('/' in x[1] for x in a.lines()[1:]); h = [x for x in a.rows(1) if x[0] == '#']; assert h == [k for k in ['#Missions', '#Stat Upgrades', '#Weapons', '#Vehicles', '#Clothing', '#Animals', '#Other'] if k in h], h
    a.found.set('x-chop', True); assert a.rows(1, 2) == ['#Missions', 'Get the Chop'] and 'Get the Chop' in a.rows(1, 3) and 'Get the Chop' not in a.rows(1)
    first = w.m.get('page').get('lines').get(2); w.play(); assert first is w.m.get('page').get('lines').get(2)
def test_soonest_first(): w = World(); w.until('Building a Life'); r = w.rows(1); assert r.index('Clock Out') < r.index("Lucia's Necklace")
def test_bad_line(): w = World(data=lambda t: t.replace('before = "Slam Dunk"', 'before = "Slam Donk"')); assert w.m.get('trouble').n() == 3 and len(w.logs) == 3 and len(w.spots()) > 90
if __name__ == '__main__':
    bad = 0
    for n, f in list(globals().items()):
        if n.startswith('test_'):
            try: f(); print('ok  ', n)
            except Exception as e: bad += 1; print('FAIL', n, type(e).__name__, str(e)[-700:])
    sys.exit(bad > 0)
