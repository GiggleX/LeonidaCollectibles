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
        from functools import cmp_to_key; from test_wide import base
        def insert(t, *a): t.set(t.n() + 1, a[-1])
        def sort(t, f):
            v = [t.d[i + 1] for i in range(t.n())]; v.sort(key=cmp_to_key(lambda a, b: -1 if one(f(a, b)) else 1 if one(f(b, a)) else 0)); [t.set(i + 1, x) for i, x in enumerate(v)]
        g = dict(ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)), pairs=lambda t: iter([[k, v] for k, v in list(t.d.items())]), tostring=show,
            type=lambda v: 'nil' if v is None else 'boolean' if isinstance(v, bool) else 'number' if isinstance(v, (int, float)) else 'string' if isinstance(v, str) else 'table',
            table=T(insert=insert, sort=sort, clear=lambda t: t.d.clear(), concat=lambda t, s='', a=1, b=None: s.join(show(t.d[i]) for i in range(int(a), int(t.n() if b is None else b) + 1))), math=T(max=max, min=min), string=base()['string'], tonumber=base()['tonumber'])
        src = {n: (LIB / (n + '.luau')).read_text(encoding='utf-8') for n in ('leonidacollectibles_story', 'leonidacollectibles_details', 'leonidacollectibles_tasks', 'leonidacollectibles_missables', 'leonidacollectibles_autos', 'leonidacollectibles_slim', 'leonidacollectibles_missed')}
        src['leonidacollectibles_missed'] = re.sub(r'(\w+): (?:any|number|string|boolean)(?=[,)])', r'\1', re.sub(r'\): (?:string|number|boolean)\??\n', ')\n', src['leonidacollectibles_missed'])).replace('local host: any', 'local host')
        if data: src['leonidacollectibles_missables'] = data(src['leonidacollectibles_missables'])
        g['require'] = lambda n: one(Lua(g).run(src[n], n)); w.story = [[m.get(1), m.get(2)] + [m.get(k) for k in range(3, m.n() + 1)] for m in (g['require']('leonidacollectibles_story').get(i) for i in range(1, 98))]
        w.done = set(); w.tasks = set(); w.other = {}; w.said = []; w.logs = []; w.found = T(); w.set = T(warn=warn, later=later); w.m = g['require']('leonidacollectibles_missed')
        def read(b, q, o):
            if b == 'highestmedal': return 1 if o in w.done else 0
            return w.other.get((b, q, o), 0)
        w.host = T(set=w.set, found=w.found, log=w.logs.append, task=lambda i: i in w.tasks, F=lambda f, *a: (re.sub(r'%[ds]', lambda m, i=iter(a): str(int(v) if isinstance(v := next(i), float) else v), f) if a else f), notify=lambda t, h, s=None: w.said.append((h, t)), read=read); w.m.get('use')(w.host); w.play(*done)
    def play(w, *names): [w.done.update(m[2:]) for m in w.story if m[1] in names]; w.m.get('look')()
    def until(w, name): w.play(*[m[1] for m in w.story[:[m[1] for m in w.story].index(name)]])
    def go(w, sec=60):   # every message; a warning is read and closed at once
        for _ in range(sec * 2):
            w.m.get('warn')(0.5); a = w.m.get('alert')
            if a is not None: w.said.append(('Last chance' if a.get('n') == 0 else 'Closing soon', one(w.m.get('lead')(a)) + ' ' + ', '.join(a.get('spots').get(i).get('name') for i in range(1, a.get('spots').n() + 1)))); w.m.get('unwarn')()
        s, w.said = w.said, []; return s
    def spots(w): t = w.m.get('spots'); return {t.get(i).get('id'): t.get(i) for i in range(1, t.n() + 1)}
    def lines(w): t = w.m.get('page').get('lines'); return [(t.get(i).get('name'), t.get(i).get('value'), t.get(i).get('cat')) for i in range(1, t.n() + 1)]
    def rows(w, c, view=1):
        l = T(); w.m.get('rows')(w.m.get('cats').get(c), view, l); return [('#' if l.get(i).get('head') else '') + l.get(i).get('name') for i in range(1, l.n() + 1)]
def test_data():
    w = World(); t = w.m.get('trouble'); assert t.n() == 0, [t.get(i) for i in range(1, t.n() + 1)]; assert len(w.spots()) == 133
    known = set()
    for f in LIB.glob('leonidacollectibles_*.luau'):
        if 'missa' not in f.name: known |= set(re.findall(r'^\s*\{ "([^"]+)"', f.read_text(encoding='utf-8'), re.M))
    items = [s.get('item') for s in w.spots().values() if s.get('item')]; assert len(items) > 25; assert not [i for i in items if i not in known]
def test_story(): c = [m[0] for m in World().story]; assert len(c) == 97 and c == sorted(c) and c[0] == 1 and c[-1] == 5
def test_side_jobs():
    w = World(); s = w.spots(); have = lambda i: w.found.get(i) is True
    assert not have('x-groceries'); w.tasks |= {0x30d513e9, 0x64957eea}; w.play()
    assert have('x-groceries') and have('x-necklace') and not have('x-flowers') and not have('x-chop')
    w.done |= {0x5c00d590, 0xae78970f}; w.play(); assert not have('x-halifax')   # two of three parts
    w.done.add(0xf17f1279); w.play(); assert have('x-halifax')
def flat(t): t = one(t); return [[x.get(i) for i in range(1, x.n() + 1)] for x in (t.get(k) for k in range(1, t.n() + 1))]
def test_doubts_steps_links():
    w = World(); s = w.spots(); note = lambda i: flat(w.m.get('notes')(s[i]))
    for i, x in s.items():
        n = note(i); assert not x.get('unsure') or n and n[0][0] == '!' and len(n[0][2]) > 9, i
        if x.get('glitch'): assert x.get('link').startswith('https://') and len(x.get('link')) < 300, i
        if x.get('link'): a = flat(w.m.get('about')(x))[-1]; assert a[0] == 'Guide' and 'https' not in a[1], a
    assert len(note('x-diablo')[0]) == 4 and note('x-diablo')[1][0] == 'i' and not note('x-sandking'); assert len(note('x-bell')) == 1
    st = flat(w.m.get('steps')(s['x-hivis'])); assert len(st) == 9 and st[0][0] == '1'; assert 'Not certain' not in one(w.m.get('text')(s['x-dumpster'])) and 'Not certain: ' in one(w.m.get('whole')(s['x-dumpster']))
    assert flat(w.m.get('about')(s['x-hivis']))[-1][1] == 'General list on Reddit: redd.it/1ytprkb'
def test_wait():   # clothes of chapter 1: nothing by itself before chapter 2, and no 'missed' for want of a tick
    w = World(); s = w.spots(); s['x-clive'].set('item', 'thing'); w.found.set('thing', True); w.until('Swamped'); assert w.found.get('x-clive') is None
    w.done.add(0xc14e510a); w.play(); assert s['x-clive'].get('tag') == 'not marked' and 'mark it as collected' in one(w.m.get('whole')(s['x-clive']))
    w.until('The End of the Road'); assert w.found.get('x-clive') is True and [n[0] for n in flat(w.m.get('notes')(s['x-dig']))] == ['!']
def test_records():   # what the game records: sure ones tick, the others tick with a warning and stay off once taken back
    w = World(); s = w.spots(); worn, hand = set(), T(); have = lambda i: w.found.get(i) is True; sure = lambda i: one(w.m.get('certain')(s[i])) is True
    w.host.set('worn', lambda c: c in worn); w.host.set('ticked', hand)
    assert not sure('x-scooter')   # the story of this save is not read yet
    w.tasks |= {0xd6b633ab, 0x5e11feed}; worn |= {0x4acc38ee, 0xf40fab04, 0x450d2a58, 0x3ca00518}; w.until('Swamped')
    assert have('x-scooter') and have('x-halifaxwatch') and not have('x-donnieshades')
    assert sure('x-scooter') and not sure('x-donnieshades') and not sure('x-bell') and not sure('x-ufo')
    w.tasks |= {0x635cc097, 0x0a8dc277, 0xc9b60901}; w.until('The End of the Road')
    assert have('x-donnieshades') and sure('x-donnieshades') and not have('x-keylento'); worn.add(0x5eef21e2); w.play(); assert have('x-keylento')   # all three pieces of one of them
    unsure = lambda i: one(w.m.get('unsure')(s[i])) is True; assert unsure('x-ufo') and not unsure('x-scooter') and 'Marked as collected, but not certain' in [n[1] for n in flat(w.m.get('notes')(s['x-ufo']))]
    w.m.get('by_hand')(s['x-ufo'], False, hand); w.found.set('x-ufo', None); w.play(); assert not have('x-ufo') and hand.get('not-x-ufo') is True
    w.m.get('by_hand')(s['x-ufo'], True, hand); w.play(); assert have('x-ufo') and hand.get('not-x-ufo') is None
    w.m.get('by_hand')(s['x-scooter'], False, hand); assert hand.get('not-x-scooter') is None
    w.other[('numconsumed', 0x24ef3d35, 'charlucia')] = 4; w.play(); assert have('x-strawberry')
def test_first_part():   # the watch goes with the first part of its mission, not with the later ones
    w = World(); s = w.spots(); w.done.add(0xae78970f); w.play(); assert s['x-halifaxwatch'].get('state') == 'open'; w.done.add(0x5c00d590); w.play(); assert s['x-halifaxwatch'].get('state') == 'closed'
def test_note_fits():
    w = World(); seen = 0
    for step in (None, 'The End of the Road'):
        if step: w.until(step)
        for i, s in w.spots().items(): n = one(w.m.get('whole')(s)); seen = max(seen, len(n)); assert len(n) <= 200, (i, len(n), n)
    print('     longest text', seen)
def test_nothing_read(): w = World(); assert w.go() == [] and w.m.get('known') is False
def test_warns_early_and_last():
    w = World(); w.until('Building a Life'); s = [x for x in w.go() if x[1].startswith('Swamped')]; assert len(s) == 1 and s[0][0] == 'Closing soon' and '2 missions away' in s[0][1], s
    assert w.go() == []; w.play('Building a Life'); assert not [x for x in w.go() if x[1].startswith('Swamped')]; w.play('Day Release'); s = [x for x in w.go() if x[1].startswith('Swamped')]; assert len(s) == 1 and s[0][0] == 'Last chance', s
    w.play('Swamped'); assert not [x for x in w.go() if x[1].startswith('Swamped')]; assert w.spots()['x-clockout'].get('state') == 'closed'
def test_off(): w = World(warn=0); w.until('Swamped'); assert w.go() == []
def test_ticked_is_silent():
    w = World(); w.until('Swamped'); [w.found.set(i, True) for i in ('x-clockin', 'x-clockout', 'x-bell')]; w.play(); assert not [x for x in w.go() if x[1].startswith('Swamped')]
def test_late_start_no_flood(): w = World(); w.until('The End of the Road'); assert w.go() == []; assert w.m.get('soon').get('spots').n() == 0
def test_later_mission_done_first():
    w = World(); w.until('Dubious Provenance'); w.play('Hidden Charges'); assert w.spots()['x-skull'].get('far') == 5
def test_auto():
    w = World(); w.until('Clear Skies'); w.found.set('k-d6587a06', True); w.done.add(0xd4f31cf4); w.other[('numconsumed', 0x24ef3d35, 'charjason')] = 1; w.play()
    assert [i for i in w.spots() if w.found.get(i)] == ['x-flush', 'x-strawberry', 'x-donniegun']
def test_side_mission_closes(): w = World(); w.until('Slam Dunk'); assert w.spots()['x-clive'].get('state') == 'open'; w.done.add(0xc14e510a); w.play(); assert w.spots()['x-clive'].get('state') == 'closed'
def test_page():
    w = World(); w.until('Overnight Charges'); l = w.lines(); assert [x[0] for x in l] == ['Timeline'] + ['Chapter %d' % i for i in range(1, 6)] + ['Any Chapter']
    assert [x[1] for x in l[3:6]] == ['hidden'] * 3 and l[1][2] == 'x-1' and l[3][2] is None, l
    r = w.rows(6); assert r[0] == '#Missions' or r[0] == '#Stat Upgrades'; assert 'UFO Abduction' in r and 'Sahara Mirage Cap' not in r
    a = World(later=True); a.until('Overnight Charges'); assert 'Sahara Mirage Cap' in a.rows(6) and all('/' in x[1] for x in a.lines()[1:]); h = [x for x in a.rows(1) if x[0] == '#']; assert h == [k for k in ['#Missions', '#Stat Upgrades', '#Weapons', '#Vehicles', '#Clothing', '#Animals', '#Other'] if k in h], h
    a.found.set('x-chop', True); assert a.rows(1, 2) == ['#Missions', 'Get the Chop'] and 'Get the Chop' in a.rows(1, 3) and 'Get the Chop' not in a.rows(1)
    first = w.m.get('page').get('lines').get(2); w.play(); assert first is w.m.get('page').get('lines').get(2)
def test_soonest_first(): w = World(); w.until('Building a Life'); r = w.rows(1); assert r.index('Clock Out') < r.index("Lucia's Necklace")
def test_bad_line(): w = World(data=lambda t: t.replace('before = "Slam Dunk"', 'before = "Slam Donk"')); assert w.m.get('trouble').n() == 3 and len(w.logs) == 3 and len(w.spots()) > 90
def test_order():   # what leads to a mission is before it in the list, but for one: missed.look goes through the list twice
    w = World(); t = (LIB / 'leonidacollectibles_details.luau').read_text(encoding='utf-8'); t = t[t.index('local STORY'):t.index('local TASKS')]; at = {}; [at.setdefault(m[1], i) for i, m in enumerate(w.story)]
    n = 0
    for l in t.splitlines():
        for a in (re.search(r'\|after=([^|]*)', l) or ['', ''])[1].split('; '): n += bool(a); assert not a or at[a] < at[l.split('|')[0]] or (a, l.split('|')[0]) == ('Fresh Evidence', "Child's Play"), (a, l)
    assert n > 90
def test_now_possible():
    w = World(); w.until('Building a Life'); w.go(); w.play('Building a Life'); s = w.go(); assert [t for h, t in s if h == 'Now possible' and t.startswith('Clock In. ') and len(t) > 20], s; assert w.go() == []
    w.play('Day Release'); s = [x for x in w.go() if x[0] == 'Now possible']; assert len(s) == 2 and s[0][1].startswith('Clock Out. ') and s[1][1].startswith('Ring the Bell! '), s
    w = World(); w.until('Slam Dunk'); assert not [x for x in w.go() if x[0] == 'Now possible']   # another save: nothing the player just did
    w = World(); w.until('Tourist Trap'); w.go(); w.found.set('x-rum', True); w.play(); assert [t for h, t in w.go() if h == 'Now possible' and t.startswith('Steal the Scooter. ')]
def test_timeline():
    def line(w): l = T(); w.m.get('rows')(w.m.get('soon'), 1, l); return [l.get(i) for i in range(1, l.n() + 1)]
    w = World(); w.until('Building a Life'); r = line(w); heads = [x.get('name') for x in r if x.get('head')]; assert heads[0] == 'Before your next mission' and len(set(heads)) == len(heads) and 'Before Swamped' in heads, heads
    left = [int(x.get('value').split()[0]) for x in r if x.get('head') and x.get('value')[0].isdigit()]; assert left == sorted(left), left
    w.play('Building a Life'); w.play('Day Release'); r = line(w); assert r[0].get('name') == 'Do it now: the clock is running' and 'x-clockout' in [x.get('id') for x in r[1:4]] and w.lines()[0][1].endswith(' now'), [x.get('name') for x in r]
    assert not [x for x in r if x.get('state') == 'closed' or w.found.get(x.get('id'))]; w.found.set('x-clockout', True); w.play(); assert 'x-clockout' not in [x.get('id') for x in line(w)]
    names = {m[1] for m in w.story}; w = World(); w.set.set('story', False); w.until('Building a Life'); assert not [x.get('name') for x in line(w) if x.get('head') and any(n in x.get('name') for n in names)] and not [x for x in line(w) if x.get('kind') == 'Mission']
if __name__ == '__main__':
    bad = 0
    for n, f in list(globals().items()):
        if n.startswith('test_'):
            try: f(); print('ok  ', n)
            except Exception as e: bad += 1; print('FAIL', n, type(e).__name__, str(e)[-700:])
    sys.exit(bad > 0)
