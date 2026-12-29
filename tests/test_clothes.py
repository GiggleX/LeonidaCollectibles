"""Clothing: the store lists, the wardrobe of a pretend game, what is kept, and the pages of the menu.
usage: python -X utf8 -I tests/test_clothes.py [file with the wardrobe of a real save]"""
import re, sys, math
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from source import whole
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); sys.setrecursionlimit(20000)
from minilua import Lua, Table as T, show
LIB = HERE.parent / 'scripts/lib'
def one(r): return r[0] if isinstance(r, list) else r
def gm(p):
    p = {'%x' * 8: '[0-9a-f]{8}', '(%-?)([^\n]+)': '(-?)([^\n]+)', '%S+': r'\S+', '(%d+) ([^\n]+)': '([0-9]+) ([^\n]+)'}.get(p, p); return re.compile(p)
def base():
    def nxt(t):
        for k in t.d: return [k, t.d[k]]
        return [None]
    def pcall(f, *a):
        try: r = f(*a)
        except LookupError as e: return [False, str(e)]
        return [True, *(r if isinstance(r, list) else [r])]
    return dict(ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)), pairs=lambda t: iter([[k, v] for k, v in list(t.d.items())]), tostring=show, next=nxt, pcall=pcall,
        type=lambda v: 'nil' if v is None else 'boolean' if isinstance(v, bool) else 'number' if isinstance(v, (int, float)) else 'string' if isinstance(v, str) else 'table',
        tonumber=lambda v, b=10: float(v) if b == 10 else int(v, int(b)), math=T(floor=math.floor), string=T(char=lambda n: chr(int(n)), lower=str.lower, gsub=lambda s, p, r: [s.replace('-', r), 0] if p == '%-' else 1 / 0, format=lambda f, *a: f % tuple(int(x) for x in a), find=lambda s, x, i=1, plain=None: (1 if re.search({'%D': '[^0-9]', '%w': '[A-Za-z0-9]'}[x], s) else None) if x in ('%D', '%w') else (s.find(x, int(i) - 1) + 1) or None, byte=lambda s, i: ord(s[int(i) - 1]), sub=lambda s, i, j=None: s[int(i) - 1:None if j is None else int(j)],
            gmatch=lambda s, p: (list(m.groups()) or [m[0]] for m in gm(p).finditer(s))),
        table=T(find=lambda t, v: next((i for i in range(1, t.n() + 1) if t.get(i) == v), None), insert=lambda t, *a: t.set(t.n() + 1, a[0]) if len(a) == 1 else ([t.set(i + 1, t.get(i)) for i in range(t.n(), int(a[0]) - 1, -1)], t.set(int(a[0]), a[1]))[1],
            clear=lambda t: t.d.clear(), concat=lambda t, s='': s.join(show(t.d[i + 1]) for i in range(t.n()))))
class Game:
    def __init__(g, wear, file=None, slot=3):
        g.wear, g.file, g.slot, g.logs, g.found = list(wear), {} if file is None else file, slot, [], T(); g.offers = set(); g.early = False; G = base()
        def get(i):
            if i >= len(g.wear): raise LookupError('no such row')
            return g.wear[int(i)]
        G['vise'] = T(wardrobe=T(count=lambda: len(g.wear), get=get))
        G['require'] = lambda n: one(Lua(G).run((LIB / (n + '.luau')).read_text(encoding='utf-8'), n))
        g.data = G['require']('leonidacollectibles_stores'); g.hashes = [g.data.get('hashes').get(i + 1) for i in range(g.data.get('groups').n())]; g.who = [g.data.get('groups').get(i + 1).get(1) for i in range(len(g.hashes))]
        g.c = G['require']('leonidacollectibles_clothes'); g.c.get('use')(T(log=g.logs.append, found=g.found, slot=lambda: g.slot, early=lambda: g.early, distance=lambda s: abs(s.get('x')) + abs(s.get('y')),
            offered=lambda h: h in g.offers, keep=lambda k, v: g.file.__setitem__(k, v) or True, get=lambda k: g.file.get(k)))
    def go(g, n=420):
        for _ in range(n): g.c.get('tick')(.03, True)
        return g
    def wait(g): g.c.set('age', 100); return g.go(460)
    def all(g, who): return [int(h[i:i + 8], 16) for h, w in zip(g.hashes, g.who) if w == who for i in range(0, len(h), 8)]
    def store(g, name): t = g.c.get('spots'); return next(t.get(i) for i in range(1, t.n() + 1) if t.get(i).get('name') == name)
    def card(g, name): t = g.store(name).get('card'); return [t.get(i) for i in range(1, t.n() + 1)]
    def sells(g, name, who): # the hashes, read here in another way
        flat = [int(h[i:i + 8], 16) for h in g.hashes for i in range(0, len(h), 8)]; ab = [chr(c) for c in range(35, 127) if c != 92]; r = g.store(name).get(who); out = []
        for k in range(1, r.n() + 1): x = g.data.get('rules').get(r.get(k)); assert x[0] == who; out += [flat[ab.index(x[i]) * 91 + ab.index(x[i + 1])] for i in range(1, len(x), 2)]
        return out
    def lines(g): t = g.c.get('page').get('lines'); return {t.get(i).get('name'): t.get(i).get('value') for i in range(1, t.n() + 1)}
REAL = [int(x, 16) for x in re.findall(r'[0-9a-f]{8}', Path(sys.argv[1]).read_text())] if len(sys.argv) > 1 else None
def test_data():
    g = Game([]); d = g.data; flat = [x for w in 'LJ' for x in g.all(w)]; assert len(flat) == len(set(flat)) > 4500
    s = [g.c.get('spots').get(i) for i in range(1, g.c.get('spots').n() + 1)]; assert len({x.get('name') for x in s}) == len(s); by = lambda c: sum(x.get('cat').get('id') == c for x in s); assert by('shoes') == 17 and by('clothes') == 68, (by('shoes'), by('clothes'))
    for x in s:
        for w in 'LJ': a = g.sells(x.get('name'), w); assert len(a) == len(set(a)) and set(a) <= set(g.all(w)), x.get('name')
def test_chapter_1():   # not read before chapter 2, what an older version kept is dropped, and unknown changes nothing
    g = Game([]); mid = g.sells('Mid 1', 'L'); g.wear = mid; g.go(); key = 'wear3'; assert len(g.file[key]) > 50; before = g.file[key]
    h = Game(mid, file=dict(g.file)); h.early = None; h.go(); assert h.file[key] == before and h.card('Mid 1')[0].startswith('Lucia: %d of' % len(mid))
    h.early = True; h.wait(); assert h.file[key] == '' and h.card('Mid 1')[0].endswith('tracked from chapter 2 on'), h.card('Mid 1'); h.wear = mid[:9]; h.wait(); assert h.file[key] == ''
    h.early = False; h.wait(); assert h.card('Mid 1')[0].startswith('Lucia: 9 of'); assert len(h.file[key]) > 50
def test_lucia_then_jason():
    g = Game([]); mid = g.sells('Mid 1', 'L'); g.wear = mid[:12] + [0x1234]; g.go(); assert g.card('Mid 1')[0] == 'Lucia: 12 of %d' % len(mid), g.card('Mid 1')
    assert g.card('Mid 1')[1].startswith('Missing: ') and g.card('Mid 1')[1].endswith('and %d more' % (len(mid) - 15)); assert 'play as Jason once' in g.card('Mid 1')[2]; assert g.found.get(g.store('Mid 1').get('id')) is None
    g.wear = mid; g.wait(); assert g.card('Mid 1')[0] == 'Lucia: %d of %d' % (len(mid), len(mid)); assert g.found.get(g.store('Mid 1').get('id')) is None, 'Jason is not known: it stays'
    g.wear = g.sells('Mid 1', 'J')[:-1]; g.wait(); assert g.found.get(g.store('Mid 1').get('id')) is None
    g.wear = g.sells('Mid 1', 'J'); g.wait(); ids = [g.store('Mid %d' % i).get('id') for i in (1, 2, 3)]; assert all(g.found.get(i) for i in ids), 'every store of the brand'
    n = len(mid); assert g.card('Mid 2') == ['Lucia: %d of %d' % (n, n), 'Jason: %d of %d' % ((len(g.wear),) * 2)]
    g.wear = g.sells('Mid 1', 'J')[1:]; g.wait(); assert g.found.get(ids[0]) is None, 'gone again: it comes back'
def test_gap_stays():
    g = Game([]); names = [s for s in ('Stock 305', "De'luge Swimwear") if g.store(s).get('gap') is not None]; g.wear = g.all('L'); g.go(); g.wear = g.all('J'); g.wait()
    for s in names: assert g.found.get(g.store(s).get('id')) is None and any('could not be read' in x for x in g.card(s))
    v = g.lines(); assert v['Shoe Stores'] == '17/17' and v['Clothing Stores'] == '%d/68' % (68 - len(names)), v
def test_not_offered():
    g = Game([]); d = g.data.get('hidden'); hid = {int(d[i:i + 8], 16) for i in range(0, len(d), 8)}; s = [g.c.get('spots').get(i) for i in range(1, g.c.get('spots').n() + 1)]
    name, w = next((x.get('name'), w) for x in s for w in 'LJ' if hid & set(g.sells(x.get('name'), w))); print('    ', name, w, len(hid))
    g.wear = [h for h in g.all('L') if h not in hid]; g.go(); g.wear = [h for h in g.all('J') if h not in hid]; g.wait(); assert g.found.get(g.store(name).get('id')) is True, g.card(name)
    v = g.lines(); assert v['Shoe Stores'] == '17/17' and v['Clothing Stores'] == '68/68', v
    g.offers = hid; g.c.get('reset')(); g.go(); assert g.found.get(g.store(name).get('id')) is None, 'offered now: it counts'
def test_kept():
    g = Game([]); w = g.sells('WHS 1', 'L')[:7]; j = g.sells('WHS 1', 'J')[:5]; g.wear = w; g.go(); g.wear = j; g.wait(); assert len(g.file['wear3']) < 1100
    h = Game(j, g.file); h.go(); a = 'Lucia: 7 of'; assert h.card('WHS 1')[0].startswith(a) and h.card('WHS 1')[2].startswith('Jason: 5 of'), h.card('WHS 1')
    h.slot = 5; h.wait(); assert h.card('WHS 1')[0].startswith(a) and 'wear5' in h.file, 'saved in another slot'
    h.slot = 9; h.c.get('reset')(); h.found.d.clear(); h.go(); assert '? of' in h.card('WHS 1')[0], 'another game loaded'
    h.slot = 3; h.c.get('reset')(); h.go(); assert h.card('WHS 1')[0].startswith(a)
    h.file['wear3'] = h.file['wear3'].replace('L', 'L9', 1); h.c.get('reset')(); h.go(); assert '? of' in h.card('WHS 1')[0], 'numbers of another version mean nothing'
def test_change_while_reading():
    g = Game([]); a = g.sells('Nola 1', 'L'); g.wear = a[:60]; [g.c.get('tick')(.03, True) for _ in range(24)]; g.c.set('age', 100)
    for _ in range(80): g.c.get('tick')(.03, True)
    g.c.set('age', 100); g.c.get('tick')(.03, True); g.wear = a[:30]; g.go(); g.wait(); assert g.card('Nola 1')[0].startswith('Lucia: 30 of'), g.card('Nola 1')
def test_rows():
    g = Game([]); shoes = g.sells('Callus 1', 'L'); g.wear = shoes[:3]; g.go(); l = g.c.get('lists'); cat = next(l.get(i) for i in range(1, l.n() + 1) if l.get(i).get('name') == 'Lucia: Shoes'); out = T()
    g.c.get('rows')(cat, 2, out); assert out.n() == 3 and out.get(1).get('tag') == 'owned'; g.c.get('rows')(cat, 1, out); assert out.n() == cat.get('total') - 3 and out.get(1).get('note').startswith('Closest store: '); g.c.get('rows')(cat, 3, out); assert out.n() == cat.get('total')
    cat = next(l.get(i) for i in range(1, l.n() + 1) if l.get(i).get('name') == 'Jason: Not Sold in Stores'); g.c.get('rows')(cat, 1, out); assert out.get(1).get('nowhere') is True
def test_chapter_said_once():
    g = Game([]); g.early = True; g.go(); page = g.c.get('page'); assert 'chapter 2' in page.get('about') and not any(l.get('about') or l.get('info') for l in [page.get('lines').get(i) for i in range(1, page.get('lines').n() + 1)])
def test_find():   # the search looks through the names of every piece
    g = Game([]); a = g.sells('Callus 1', 'L'); g.wear = a[:1]; g.go(); c = g.c; got = []; add = lambda s, own: got.append((s.get('name'), one(own) is True, s.get('nowhere'), s.get('tag'), s.get('id')))
    for i in range(int(c.get('groups'))): c.get('find')('3 hole', i + 1, add)
    assert got and all(re.search(r'(?i)\b3.hole', x[0]) for x in got) and len({x[4] for x in got}) == len(got), got[:5]; assert any(not x[2] for x in got), 'one of them is sold somewhere'
    l = c.get('lists'); i = next(i for i in range(1, l.n() + 1) if l.get(i).get('name') == 'Lucia: Shoes'); out = T(); c.get('rows')(l.get(i), 2, out); s = out.get(1); got.clear(); c.get('find')(s.get('name').lower().split('(')[0].replace('-', ' ').strip(), i, add); assert any(x[4] == s.get('id') and x[1] and x[3] == 'owned' for x in got), (s.get('name'), got)
    print('     3 hole:', len(got) and 'found')
def test_real_save():
    if REAL is None: return print('     (no wardrobe file)')
    g = Game(REAL).go(); v = g.lines(); print('    ', g.logs, {k: x for k, x in v.items() if not k.startswith('Jason')}); assert ' 0 made for the other one' in g.logs[0]
# --- the pages of the menu
NAMES = ['What Next', 'Stunts', 'Missables', 'Clothing', 'Settings']
def pages(saved=None, names=NAMES):
    G = base(); m = one(Lua(G).run((LIB / 'leonidacollectibles_pages.luau').read_text(encoding='utf-8'), 'pages')); lst = T([T(name=n) for n in names]); kept = []
    m.get('use')(lst, saved, kept.append); return m, (lambda: [lst.get(i).get('name') for i in range(1, m.get('n') + 1)]), kept, lst
def test_pages():
    m, seen, kept, lst = pages(); assert seen() == NAMES; assert one(m.get('toggle')('Stunts')) is True; assert seen() == ['What Next', 'Missables', 'Clothing', 'Settings'] and lst.n() == 5 and lst.get(5).get('name') == 'Stunts'
    assert one(m.get('toggle')('Settings')) is False and 'Settings' in seen(); assert one(m.get('move')('Clothing', -1)) == 3; assert one(m.get('move')('What Next', -1)) == 1; assert one(m.get('value')()) == '4 of 5', one(m.get('value')())
    m2, seen2, _, _ = pages(kept[-1]); assert seen2() == seen() == ['What Next', 'Clothing', 'Missables', 'Settings'], seen2()
    one(m2.get('toggle')('Stunts')); assert seen2() == ['What Next', 'Stunts', 'Clothing', 'Missables', 'Settings']; m2.get('reset')(); assert seen2() == NAMES
    m3, seen3, _, _ = pages('Settings\n-Clothing\nGone\nWhat Next\n-Settings'); assert seen3() == ['Settings', 'What Next', 'Stunts', 'Missables'], seen3()
    r = T(); m3.get('rows')(r, T()); assert r.n() == 5 and [r.get(i).get('tag') for i in (1, 2)] == ['Always', 'Hidden']
def test_page_titles():
    """Another name on the screen, the same page in the settings."""
    names = ['What Next', 'Places', 'Settings']; m, seen, kept, lst = pages(None, names); r = T(); m.get('rows')(r, T()); assert [r.get(i).get('name') for i in (1, 2, 3)] == names and seen() == names
    # saved by 1.0, with pages that are gone: the new order, and what was hidden stays hidden
    names = ['What Next', 'Story & Tasks', 'Crime', 'Collectibles', 'Stunts', 'Settings']; m, seen, kept, lst = pages('Settings\n-Collectibles\nJobs\n-More\nWhat Next\n-Stunts', names); assert 'Crime' in seen() and 'Collectibles' not in seen() and 'Stunts' not in seen(), seen()
def test_story_page():
    """Not there while story and tasks are off, also not in Menu Pages, and back where it was."""
    names = ['What Next', 'Story & Tasks', 'Jobs', 'Settings']; m, seen, kept, lst = pages(None, names); r = T(); m.get('rows')(r, T()); assert seen() == ['What Next', 'Jobs', 'Settings'] and [r.get(i).get('page') for i in range(1, r.n() + 1)] == seen() and one(m.get('value')()) == '3 of 3'
    assert one(m.get('move')('Jobs', -1)) == 1 and seen() == ['Jobs', 'What Next', 'Settings']; assert one(m.get('move')('Jobs', 1)) == 2; assert one(m.get('move')('Jobs', 1)) == 3
    m.get('show_story')(True, False); assert m.get('missables') is False; m.get('show_story')(True); assert m.get('missables') is True
    m.get('show_story')(True); assert set(seen()) == set(names) and lst.n() == 4; m.get('show_story')(False); assert 'Story & Tasks' not in seen()
def test_pages_without_a_tab():
    G = base(); m = one(Lua(G).run((LIB / 'leonidacollectibles_pages.luau').read_text(encoding='utf-8'), 'pages')); lst = T([T(name='A'), T(name='Map', sub=True), T(name='Settings')]); m.get('use')(lst, None, lambda t: None)
    assert [lst.get(i).get('name') for i in (1, 2, 3)] == ['A', 'Settings', 'Map'] and m.get('n') == 2; m.get('toggle')('A'); assert [lst.get(i).get('name') for i in (1, 2, 3)] == ['Settings', 'A', 'Map']
def test_page_texts():
    assert 'L(parts.pages.title(PAGES[page_i].name))' in whole(LIB.parent).replace('\t', '    ')
    for f in LIB.glob('leonidacollectibles_lang_*.luau'):
        x = f.read_text(encoding='utf-8'); assert all(x.count(w) == 1 for w in ('["100% Checklist"] =', '["Exploration"] =', '["%d more were found before, and')) and 'Extras page' not in x, f.name
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_'): f(); print('ok  ', n)
