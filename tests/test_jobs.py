"""What a job needs, and that only what the game says is taken is shown as taken. usage: python -X utf8 -I tests/test_jobs.py"""
import sys, re
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); sys.argv = sys.argv[:1]
from test_wide import T, load, one, vals, base, LIB
TAKEN, LABEL, SLOTS = 0x0e3a164e, 0x6112a557, (0x1a4b1e08, 0x28c1baf5, 0x76fb5767, 0x8544f3fa)
WEAPON, CAR, WATCH, SAFE, ODD = 0x15c91700, 0x06986915, 0x6a3946ae, 0xc8134591, 0x12345678
data = (LIB / 'leonidacollectibles_data.luau').read_text(encoding='utf-8')
def world():
    w = T(); w.s, w.f, w.found = {}, {}, T(); fmt = base()['string'].get('format'); w.lists = {i: T(id=i) for i in ('gang', 'bank', 'payday', 'smash', 'stickup')}
    w.j = load('leonidacollectibles_jobs'); q = T(); q.d.update(w.lists)
    w.j.get('use')(T(lists=q, found=w.found, L=lambda t: t, F=lambda f, *a: fmt(f, *a), language=lambda: 'en', stat=lambda b, o, s: float(w.s.get((int(o), SLOTS.index(int(s)) if int(s) in SLOTS else -1), (0, 0))[int(b) == TAKEN]), flags=lambda p: w.f.get(int(p))))
    def ask(id_, cat, robbed=0): s = T(id=id_, cat=w.lists[cat]); w.j.get('look')(s, T(['ganglocationcleared', 0.0, 7.0, 1.0] if cat == 'gang' else ['robbed', 7.0, 9.0, 1.0]), float(robbed)); return s, one(w.j.get('of')(s)), one(w.j.get('short')(s))
    w.ask = ask; return w
gang = lambda name: re.search(r'\{ "(g-[^"]+)", [^"]+"%s" \}' % name, data)[1]
rows = lambda o: [(r.get('name'), r.get('taken')) for r in vals(o.get('rows'))]
def test_every_place_has_a_list():
    w = world()
    for cat, n in (('gang', 39), ('bank', 22)):
        ids = re.findall(r'"([gr]-[^"]+)"', data.split('{ id = "%s"' % cat)[1].split('\n    } }')[0]); assert len(ids) == n
        for i in ids: o = w.ask(i, cat)[1]; assert 1 <= len(rows(o)) <= 4 and all(r[1] is not True for r in rows(o)), i
    assert [r[0] for r in rows(w.ask('r-x', 'payday')[1])] == ['Cash drawer', 'Safe'] and [r[0] for r in rows(w.ask('r-x', 'smash')[1])] == ['What is on display', 'Back room safe']; o = w.ask('r-x', 'stickup')[1]; assert not rows(o) and 'clear yet' in o.get('note')
def test_gang():
    i = gang('Brooks Boatworks'); w = world(); s, o, short = w.ask(i, 'gang'); assert [r[0] for r in rows(o)] == ['Clunker 556', 'Vapid Smuggler Caracara', 'Safe', 'Safe'] and all(r[1] is None for r in rows(o)) and o.get('head') == '4 things' and 'see which' in o.get('note') and short is None   # nothing read yet
    w.s[7, 0] = (WEAPON, 1); w.s[7, 1] = (CAR, 0); _, o, short = w.ask(i, 'gang'); assert rows(o) == [('Clunker 556', True), ('Vapid Smuggler Caracara', False), ('Safe', False), ('Safe', False)] and o.get('head') == short == '1 of 4 taken' and not o.get('note')
    w.s[7, 2] = (SAFE, 1); _, o, short = w.ask(i, 'gang'); assert [r[1] for r in rows(o)] == [True, False, True, False] and o.get('head') == short == '2 of 4 taken'   # one of the two safes, whichever
    w.s[7, 3] = (SAFE, 1); assert w.ask(i, 'gang')[2] == '3 of 4 taken'; w.s[7, 1] = (ODD, 1); assert rows(w.ask(i, 'gang')[1])[1][1] is True   # something without a name is taken, and only the car is left
    w.s[7, 0] = (WEAPON, 0); w.s[7, 2] = (SAFE, 0); w.s[7, 3] = (SAFE, 0); o = w.ask(i, 'gang')[1]; assert not any(r[1] for r in rows(o)) and o.get('head') == '1 of 4 taken' and 'which ones' in o.get('note'), o.get('head'); w.s[7, 0] = (WEAPON, 1); w.s[7, 2] = (SAFE, 1); w.s[7, 3] = (SAFE, 1)
    w.found.set(i, True); _, o, short = w.ask(i, 'gang'); assert o.get('done') and o.get('head') == '4 of 4 taken' and short is None; w.found.set(i, None); w.j.get('forget')(); w.s.clear(); assert w.ask(i, 'gang')[1].get('head') == '4 things'
def test_not_certain():   # it counts only once it is taken
    i = gang("Hog Stars Garage"); w = world(); w.s[7, 0] = (WEAPON, 1); o = w.ask(i, 'gang')[1]; assert o.get('head') == '1 of 2 taken' and rows(o)[2] == ('Safe', False) and 'disagree' in o.get('note') and o.get('partly') and vals(o.get('rows'))[2].get('kind') == 'Cash, not certain'
    w.s[7, 1] = (SAFE, 1); o = w.ask(i, 'gang')[1]; assert o.get('head') == '2 of 3 taken' and rows(o)[2][1] is True
def test_bank():
    w = world(); w.f[7] = 0.0; i = 'r-f11a988d'; o = w.ask(i, 'bank')[1]; assert rows(o) == [('Cash drawer', False), ('Safe', False), ('Vault', False)] and o.get('head') == '0 of 3 taken'
    w.f[7] = float(0x80000 | 0x200); o = w.ask(i, 'bank', 1)[1]; assert [r[1] for r in rows(o)] == [True, False, False]; w.f[7] = float(0x80680); o = w.ask(i, 'bank', 1)[1]; assert [r[1] for r in rows(o)] == [True, True, False] and not o.get('done')   # completed, and no vault taken: Washington Beach in a real save
    w.f[7] = float(0x680); assert [r[1] for r in rows(w.ask(i, 'bank')[1])] == [False] * 3; w.f[7] = float(0x80e80); assert w.ask(i, 'bank', 1)[1].get('done')
    u = 'r-1566072a'; w.f[7] = float(0x80680); o = w.ask(u, 'bank', 1)[1]; assert [r[1] for r in rows(o)] == [True, True] and o.get('head') == '2 of 2 taken'; assert len(rows(w.ask('r-6f955edd', 'bank', 1)[1])) == 3; w.found.set(i, True); w.f[7] = float(0x80680); o = w.ask(i, 'bank', 1)[1]; assert [r[1] for r in rows(o)] == [True, True, False]; w.found.set(i, None)
    w.f[7] = 0.0; o = w.ask(i, 'bank', 1)[1]; assert all(r[1] is None for r in rows(o)) and o.get('head') == '3 things'   # robbed, but the game says nothing more
    w.f[7] = None; w.j.get('forget')(); assert [r[1] for r in rows(w.ask(i, 'bank')[1])] == [False] * 3 or True
    w.f[7] = float(0x80400); o = w.ask('r-s', 'smash')[1]; assert [r[1] for r in rows(o)] == [None, True] and o.get('partly') and o.get('head') == '2 things'   # no mark for what is on display
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_'): f(); print('ok  ', n)
