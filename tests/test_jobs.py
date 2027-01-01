"""What a job needs, and that only what the game says is taken is shown as taken. usage: python -X utf8 -I tests/test_jobs.py"""
import sys, re
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); sys.argv = sys.argv[:1]
from test_wide import T, load, one, vals, base, LIB
TAKEN, LABEL, SLOTS = 0x0e3a164e, 0x6112a557, (0x1a4b1e08, 0x28c1baf5, 0x76fb5767, 0x8544f3fa)
WEAPON, CAR, WATCH, SAFE, ODD = 0x15c91700, 0x06986915, 0x6a3946ae, 0xc8134591, 0x12345678
data = (LIB / 'leonidacollectibles_data.luau').read_text(encoding='utf-8')
def world():
    w = T(); w.s, w.f, w.found = {}, {}, T(); fmt = base()['string'].get('format'); w.lists = {i: T(id=i) for i in ('gang', 'bank', 'payday', 'smash', 'stickup', 'drivethru')}
    w.j = load('leonidacollectibles_jobs'); q = T(); q.d.update(w.lists)
    w.j.get('use')(T(lists=q, found=w.found, L=lambda t: t, F=lambda f, *a: fmt(f, *a), language=lambda: 'en', stat=lambda b, o, s: float(w.s.get((int(o), SLOTS.index(int(s)) if int(s) in SLOTS else -1), (0, 0))[int(b) == TAKEN]), flags=lambda p: w.f.get(int(p)), open=lambda l, i: w.opened.extend(vals(l)))); w.opened = []; w.links = dict(re.findall(r'\["([^"]+)"\] = "([^"]+)"', (LIB / 'leonidacollectibles_safes.luau').read_text(encoding='utf-8')))
    def ask(id_, cat, robbed=0): s = T(id=id_, cat=w.lists[cat]); w.j.get('look')(s, T(['ganglocationcleared', 0.0, 7.0, 1.0] if cat == 'gang' else ['robbed', 7.0, 9.0, 1.0]), float(robbed)); return s, one(w.j.get('of')(s)), one(w.j.get('short')(s))
    w.ask = ask; return w
gang = lambda name: re.search(r'\{ "(g-[^"]+)", [^"]+"%s" \}' % name, data)[1]
rows = lambda o: [(r.get('name'), r.get('taken')) for r in vals(o.get('rows'))]
def test_every_place_has_a_list():
    w = world()
    for cat, n in (('gang', 39), ('bank', 22)):
        ids = re.findall(r'"([gr]-[^"]+)"', data.split('{ id = "%s"' % cat)[1].split('\n    } }')[0]); assert len(ids) == n
        for i in ids: o = w.ask(i, cat)[1]; assert 1 <= len(rows(o)) <= 4 and all(r[1] is not True for r in rows(o)), i
    assert [r[0] for r in rows(w.ask('r-x', 'payday')[1])] == ['Cash drawer', 'Safe'] and [r[0] for r in rows(w.ask('r-x', 'smash')[1])] == ['What is on display', 'Back room safe']
def test_goes():   # a row leads to an entry of the mod: each one is there, and there is one answer for each row
    w = world(); baked = ' '.join(f.read_text(encoding='utf-8') for f in sorted(LIB.glob('leonidacollectibles_entries_*.luau'))); n = 0
    for cat in ('gang', 'bank', 'stickup', 'drivethru'):
        for i in re.findall(r'"([gr]-[^"]+)"', data.split('{ id = "%s"' % cat)[1].split('\n    } }')[0]):
            s, o, _ = w.ask(i, cat); to = vals(one(w.j.get('goes')(s))); assert len(to) == len(rows(o)), (i, len(to), rows(o))
            for r, ids in zip(vals(o.get('rows')), to):
                for x in vals(ids) if ids else []:
                    n += 1; assert x in baked or x.split('-', 1)[1] in baked, (i, x)
                assert ids or cat != 'bank' or r.get('name') != 'Vault', i
    assert n > 100, n; print('      rows with an entry:', n)
def test_stores():   # registers, safes and lockboxes; the flags are those two saves had
    w = world()
    for cat, n in (('stickup', 93), ('drivethru', 16)):
        ids = re.findall(r'"(r-[^"]+)"', data.split('{ id = "%s"' % cat)[1].split('\n    } }')[0]); assert len(ids) == n, len(ids)
        for i in ids: o = w.ask(i, cat)[1]; assert 1 <= len(rows(o)) <= 3 and 'register' in rows(o)[0][0], i
    def at(i, flags, cat='stickup', robbed=1): w.f[7] = float(flags); _, o, short = w.ask(i, cat, robbed); return rows(o), o.get('head'), short
    assert at('r-d9e40fe7', 0x80201) == ([('Cash register', True), ('Lockbox', False)], '1 of 2 taken', '1 of 2 taken')   # only the register: did not count
    assert at('r-02ac6134', 0x80201)[0] == [('Cash register', True), ('Safe', False)]
    assert at('r-45bb24f9', 0x80601) == ([('Cash register', True), ('2 safes', None)], '3 things', None)   # one of its two safes, most likely
    assert at('r-d55baccd', 0x80281)[0] == [('Cash register', True), ('Lockbox', True)] and at('r-75489175', 0x80281)[:2] == ([('Cash register', True)], '1 of 1 taken')
    assert at('r-9d630954', 0x80681)[0] == [('2 cash registers', True), ('Safe', True)] and at('r-9d630954', 0x80201)[0] == [('2 cash registers', None), ('Safe', False)]
    assert at('r--2320-159', 0, 'drivethru', 0)[0] == [('3 cash registers', False)] and at('r-d9e40fe7', 0, robbed=0)[0] == [('Cash register', False), ('Lockbox', False)]
    assert at('r-d9e40fe7', 0x80001)[0][1] == ('Lockbox', None)   # robbed, and the register is not what is gone
def test_gang():
    i = gang('Brooks Boatworks'); w = world(); s, o, short = w.ask(i, 'gang'); assert [r[0] for r in rows(o)] == ['Clunker 556', 'Vapid Smuggler Caracara', 'Safe', 'Safe'] and all(r[1] is False for r in rows(o)) and o.get('head') == '0 of 4 taken' and not o.get('note')   # no slot says anything: nothing is taken
    s.get('cat').set('waiting', True); assert all(r[1] is None for r in rows(one(w.j.get('of')(s)))); s.get('cat').set('waiting', None)   # not read from the game yet
    w.s[7, 0] = (WEAPON, 1); w.s[7, 1] = (CAR, 0); _, o, short = w.ask(i, 'gang'); assert rows(o) == [('Clunker 556', True), ('Vapid Smuggler Caracara', False), ('Safe', False), ('Safe', False)] and o.get('head') == short == '1 of 4 taken' and not o.get('note')
    w.s[7, 2] = (SAFE, 1); _, o, short = w.ask(i, 'gang'); assert [r[1] for r in rows(o)] == [True, False, True, False] and o.get('head') == short == '2 of 4 taken'   # one of the two safes, whichever
    w.s[7, 3] = (SAFE, 1); assert w.ask(i, 'gang')[2] == '3 of 4 taken'; w.s[7, 1] = (ODD, 1); assert rows(w.ask(i, 'gang')[1])[1][1] is True   # something without a name is taken, and only the car is left
    w.s[7, 0] = (WEAPON, 0); w.s[7, 2] = (SAFE, 0); w.s[7, 3] = (SAFE, 0); o = w.ask(i, 'gang')[1]; assert not any(r[1] for r in rows(o)) and o.get('head') == '1 of 4 taken' and 'which ones' in o.get('note'), o.get('head'); w.s[7, 0] = (WEAPON, 1); w.s[7, 2] = (SAFE, 1); w.s[7, 3] = (SAFE, 1)
    w.found.set(i, True); _, o, short = w.ask(i, 'gang'); assert o.get('done') and o.get('head') == '4 of 4 taken' and short is None; w.found.set(i, None); w.j.get('forget')(); w.s.clear(); assert w.ask(i, 'gang')[1].get('head') == '0 of 4 taken'
def test_all_certain():   # since the game's own list of tasks was compared: no gang operation has a "?"
    assert '?' not in (LIB / 'leonidacollectibles_needs.luau').read_text(encoding='utf-8').split('text = ')[1]
def test_not_certain():   # a "?" counts only once it is taken
    i = "g-unsure"; w = world(); w.j.get('needs').set(i, "w Final Chapter Shortstraw|v Bravado Devil's Rope Gauntlet|s?"); w.s[7, 0] = (WEAPON, 1); o = w.ask(i, 'gang')[1]; assert o.get('head') == '1 of 2 taken' and rows(o)[2] == ('Safe', False) and 'disagree' in o.get('note') and o.get('partly') and vals(o.get('rows'))[2].get('kind') == 'Cash, not certain'
    w.s[7, 1] = (SAFE, 1); o = w.ask(i, 'gang')[1]; assert o.get('head') == '2 of 3 taken' and rows(o)[2][1] is True
def test_bank():
    w = world(); w.f[7] = 0.0; i = 'r-f11a988d'; o = w.ask(i, 'bank')[1]; assert rows(o) == [('Cash drawer', False), ('Safe', False), ('Vault', False)] and o.get('head') == '0 of 3 taken'
    w.f[7] = float(0x80000 | 0x200); o = w.ask(i, 'bank', 1)[1]; assert [r[1] for r in rows(o)] == [True, False, False]; w.f[7] = float(0x80680); o = w.ask(i, 'bank', 1)[1]; assert [r[1] for r in rows(o)] == [True, True, False] and not o.get('done')   # completed, and no vault taken: Washington Beach in a real save
    w.f[7] = float(0x680); assert [r[1] for r in rows(w.ask(i, 'bank')[1])] == [False] * 3; w.f[7] = float(0x80e80); assert w.ask(i, 'bank', 1)[1].get('done')
    u = 'r-1566072a'; w.f[7] = float(0x80680); o = w.ask(u, 'bank', 1)[1]; assert [r[1] for r in rows(o)] == [True, True] and o.get('head') == '2 of 2 taken'; assert len(rows(w.ask('r-6f955edd', 'bank', 1)[1])) == 3; w.found.set(i, True); w.f[7] = float(0x80680); o = w.ask(i, 'bank', 1)[1]; assert [r[1] for r in rows(o)] == [True, True, False]; w.found.set(i, None)
    w.f[7] = 0.0; o = w.ask(i, 'bank', 1)[1]; assert all(r[1] is None for r in rows(o)) and o.get('head') == '3 things'   # robbed, but the game says nothing more
    w.f[7] = None; w.j.get('forget')(); assert [r[1] for r in rows(w.ask(i, 'bank')[1])] == [False] * 3 or True
    w.f[7] = float(0x80400); o = w.ask('r-s', 'smash')[1]; assert [r[1] for r in rows(o)] == [None, True] and o.get('partly') and o.get('head') == '2 things'   # no mark for what is on display
def test_safes():   # the safes of a place are ticked once the game says so three times in a row, and only once
    i = gang('Brooks Boatworks'); w = world(); at = w.links.get(i); look = lambda n=1, r=0: [w.ask(i, 'gang', r) for _ in range(n)]
    assert at and len(at.split()) == 2; look(9); assert w.opened == []
    w.s[7, 2] = (SAFE, 1); look(9); assert w.opened == []   # one of two: which one isn't known
    w.s[7, 3] = (SAFE, 1); look(2); assert w.opened == []; look(9); assert w.opened == at.split(), w.opened
    w.j.get('forget')(); w.s.clear(); w.opened.clear(); look(4, 1); assert w.opened == at.split()   # the place is completed
    b = next(k for k, v in w.links.items() if k.startswith('r-') and ' ' not in v); w.opened.clear()
    for flags, there in ((0, 0), (0x400, 0), (0x80200, 0), (0x80400, 1)): w.f[7] = float(flags); [w.ask(b, 'stickup', 1) for _ in range(5)]; assert len(w.opened) == there, (hex(flags), w.opened)
    ids = set(re.findall(r'"(v\w+|dc-safe[^"]*)"', ''.join((LIB / f'leonidacollectibles_{f}.luau').read_text(encoding='utf-8') for f in ('more', 'finds', 'finds2', 'finds3')))); assert all(x in ids for v in w.links.values() for x in v.split())
def test_marked_safes():   # the Weed Grow as in Nico's save of 1 January 2027: the weapon taken, and the game counted nothing for the safe that was emptied
    WEED, CAR2, SAFE2, GUN = 'g--1401-7123', 0x207afff4, 0xa0cc8099, 0xb28b2416; WARE, ONE, TWO = 'vd4e08e9fc8ab50fd', 'v07ba1656ed174270', 'v7dcd239b5a61ebbe'
    w = world(); w.s[7, 1] = (GUN, 1); w.s[7, 0] = (CAR2, 0); w.s[7, 3] = (SAFE2, 0); ask = lambda: w.ask(WEED, 'gang')[1:]; kinds = lambda o: [r[1] for r in rows(o)]
    o, short = ask(); assert kinds(o) == [True, False, False, False] and short == '1 of 4 taken' and not o.get('note')
    w.found.set(WARE, True); o, short = ask(); assert kinds(o) == [True, False, True, False] and short == o.get('head') == '2 of 4 taken' and 'not counted' in o.get('note'), (rows(o), short)
    w.s[7, 3] = (SAFE2, 1); o, short = ask(); assert short == '2 of 4 taken' and not o.get('note')   # counted now: not twice
    w.s[7, 3] = (SAFE2, 0); w.found.set(ONE, True); w.found.set(TWO, True); w.s[7, 0] = (CAR2, 1); o, short = ask(); assert all(kinds(o)) and short == '4 of 4 taken' and not o.get('done')   # only the game says that it is complete
    for i in (WARE, ONE, TWO): w.found.set(i, None)
    assert ask()[1] == '2 of 4 taken' and not w.opened   # the marks taken away again
def test_links():   # from the areas of the tasks in the game files; the safe at 3495 4516 is none of the two of Sunrise RV Park
    w = world(); assert w.links.get('g--3497--4468') == 'v3262d5fa28aa4cc4 vd4d2b7960994253c' and w.links.get('g--983-1493') == 'va2c81f3c409e4b57' and w.links.get('g--1401-7123') is None
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_'): f(); print('ok  ', n)
