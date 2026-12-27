"""Standout vehicles without a code of their own: ticked by set. usage: python -X utf8 -I tests/test_sets.py"""
import re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); sys.setrecursionlimit(20000)
from minilua import Lua, Table as T
LIB = HERE.parent / 'scripts/lib'
def one(r): return r[0] if isinstance(r, list) else r
G = dict(ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)), pairs=lambda t: iter([[k, v] for k, v in list(t.d.items())]), table=T(insert=lambda t, v: t.set(t.n() + 1, v)))
load = lambda n: one(Lua(dict(G)).run((LIB / (n + '.luau')).read_text(encoding='utf-8').replace('} :: any', '}'), n))
added = load('completionist_added')
def seq(t): return [t.get(i) for i in range(1, t.n() + 1)]
def make(rows, known=()):
    m = load('completionist_sets'); L = T()
    for c, s, u in rows: L.set(L.n() + 1, T(codes=arr(c), spots=arr(s), maybe=arr(u)))
    k = T()
    for c in known: k.set(c, True)
    m.get('use')(L, k); return m
def arr(v):
    t = T()
    for x in v: t.set(t.n() + 1, x)
    return t
class Play:
    def __init__(p, m): p.m, p.on, p.found, p.near, p.log = m, set(), T(), [], []
    def look(p):
        def tick(i): p.found.set(i, True); p.log.append(('tick', i))
        def sure(i): p.found.set(i, True); p.log.append(('sure', i))
        p.m.get('sync')(lambda c: c in p.on, p.found, lambda ids: next((i for i in p.near if i in seq(ids)), None), tick, sure); r, p.log = p.log, []; return r
R = [([1, 2], ['a', 'b'], []), ([3, 4], ['c'], ['u'])]
def test_closest_of_the_set():
    p = Play(make(R)); p.look(); p.near = ['c', 'b', 'a']; p.on = {1}; assert p.look() == [('tick', 'b')], 'c is closer, but of another set'; assert p.look() == []
    p.on = {1, 2}; p.near = []; assert p.look() == [('sure', 'a')], 'the last one of a set, wherever you are'
def test_found_before_the_mod():
    p = Play(make(R)); p.near = ['a']; p.on = {1}; assert p.look() == [], 'already counted at the start: which one is not known'; assert p.look() == []
    p.on = {1, 2}; p.near = ['b']; p.look(); assert seq(arr([i for i in 'ab' if p.found.get(i)])) == ['a', 'b']
def test_too_far_and_two_at_once():
    p = Play(make(R)); p.look(); p.on = {1}; assert p.look() == []
    p = Play(make(R)); p.look(); p.near = ['c', 'u']; p.on = {3, 4}; assert p.look() == [], 'two at once'
def test_maybe():
    p = Play(make(R)); p.look(); p.near = ['u', 'c']; p.on = {3}; assert p.look() == [('tick', 'u')]; p.on = {3, 4}; assert p.look() == [('tick', 'c')]
    p = Play(make(R)); p.on = {3, 4}; assert p.look() == [], 'a set with places missing is never filled in'
def test_other_save_and_own_codes():
    p = Play(make(R)); p.look(); p.m.get('reset')(); p.near = ['a']; p.on = {1}; assert p.look() == [], 'another save: what it has is not new'
    p = Play(make(R, known=[1])); p.look(); p.near = ['a']; p.on = {1}; assert p.look() == [], 'has a spot of its own'
    p.found.set('a', True); p.on = {1, 2}; assert p.look() == [('sure', 'b')]
def test_the_real_lists():
    spots = {t.get(1): t for t in seq(added.get('spots').get('standout'))}; codes, places = [], []
    for g in seq(added.get('sets')):
        codes += seq(g.get('codes')); places += seq(g.get('spots')); assert g.get('codes').n() >= g.get('spots').n()
        for i in seq(g.get('spots')) + seq(g.get('maybe')): assert i in spots and spots[i].get('keys') is None, i
    assert len(codes) == len(set(codes)) and len(places) == len(set(places)); mine = {c for t in spots.values() if t.get('keys') for c in seq(t.get('keys'))}; assert not mine & set(codes)
    lists = (LIB / 'completionist_lists.luau').read_text(encoding='utf-8'); assert not [c for c in codes if '%x' % c in lists]
def start(own):
    """The part of completionist.luau that puts the added entries and your own codes into the lists, run for real."""
    main = (LIB.parent / 'completionist.luau').read_text(encoding='utf-8'); cut = lambda a, b: main[main.index(a):main.index(b, main.index(a))]
    fn = cut('function parts.added.all_keys(', '\nlocal cats').replace('(id: string, own: any): any', '(id, own)'); src = fn + '\n' + cut('-- lib/completionist_own.luau, if', 'for id, at in pairs(parts.added.places)')
    got = {}; lists = T(); known = {}
    for name in ('standout', 'flamingo'): c = T(id=name, spots=T()); c.get('spots').set(1, T(**{'keys': arr([7])})); c.get('spots').get(1).set(1, 'k-old'); lists.set(lists.n() + 1, c); got[name] = c.get('spots')
    def need(n):
        if own is None: raise LookupError(n)
        return own
    def pcall(f, *a):
        try: return [True, f(*a)]
        except LookupError as e: return [False, str(e)]
    def clone(t):
        c = T()
        for k, v in t.d.items(): c.set(k, v)
        return c
    parts = T(added=load('completionist_added'), codes=T(), sets=T(use=lambda l, k: known.update(k.d)))
    g = dict(G, parts=parts, all_data=lists, require=need, pcall=pcall, type=lambda v: 'table' if isinstance(v, T) else 'string')
    g['table'] = T(insert=lambda t, v: t.set(t.n() + 1, v), remove=lambda t, i: None, clone=clone); Lua(g).run(src, 'start')
    return {s.get(1): (seq(s.get('keys')) if s.get('keys') else []) for s in seq(got['standout'])}, parts.get('codes').d, known
def test_own_codes_reach_every_entry():
    rows, codes, known = start(None); assert rows['k-old'] == [7] and len(rows) == 82 and rows['s-cheetah-1010'] == [] and rows['s-ahol-blista'] == [0xa703f269] and not known
    own = T(codes=T(), keys=T()); own.get('codes').set('f-1', 5)
    for i in rows: own.get('keys').set(i, arr([99])) if i[0] == 's' and not rows[i] else None
    rows, codes, known = start(own); assert codes == {'f-1': 5} and known == {99: True}; assert all(k for k in rows.values()), [i for i, k in rows.items() if not k]
def test_no_standout_code_by_hand():   # each link has to come from the game's files and the free sources, through build_added.py
    rows = [l.split('\t') for l in (LIB.parent.parent / 'tools/added_names.tsv').read_text(encoding='utf-8').splitlines() if l[0] != '#']
    assert sum(r[0] == 'standout' for r in rows) == 81 and not [r for r in rows if r[0] == 'standout' and r[2] != '-']
    rows = start(None)[0]; assert sorted(i for i in rows if not rows[i]) == ['s-applesauce-bobcat', 's-audacity-sanchez', 's-axanthic-transgressor', 's-brets-rebel', 's-cheetah-1010', 's-class-act-comet', 's-emancipator-stallion', 's-final-chapter-avarus', 's-highwayman-sanchez', 's-holdout-sungrazer', 's-memorial-sanchez', 's-midnight-sun-avarus', 's-monarch-avarus', 's-obsidian-sovereign', 's-preziosa-cheetah']
def test_discovered_counts():
    main = (LIB.parent / 'completionist.luau').read_text(encoding='utf-8'); a = main.index('function parts.met('); src = main[a:main.index('\nend\n', a) + 4].replace('(cat: any, code: number): boolean', '(cat, code)')
    asked = []; parts = T(); call = lambda n, sig, who, kind, code: asked.append((n, who, kind)) or code == 5
    Lua(dict(G, parts=parts, vise=T(native=T(call=call)), pcall=lambda f, *a: [True, f(*a)])).run(src, 'met'); f = lambda *a: one(parts.get('met')(*a))
    assert f(T(id='standout'), 5) and not f(T(id='standout'), 6) and not f(T(id='variant'), 5); assert asked == [('PLAYER::_GET_HAS_PLAYER_DISCOVERED_CHARACTER_NAME_SP', 0, 3)] * 2
    assert main.count('is_done(cat.base, name) or parts.met(cat, name)') == 1 and main.count('is_done(cat.base, code) or parts.met(cat, code)') == 1
def test_the_count_of_the_page():
    import struct
    main = (LIB.parent / 'completionist.luau').read_text(encoding='utf-8'); a = main.index('function parts.studied('); src = main[a:main.index('\nend\n', a) + 4].replace('(): number?', '()').replace('{} \n', '{}\n')
    def run(have):
        buf = T(writeu32=lambda b, o, v: b.set(o, v), fill=lambda b, o, v: b.set('v', 0), readi32=lambda b, o: b.get('v'))
        def call(n, sig, i, o):
            assert n == 'STATS::STAT_ID_GET_INT' and i.get(0) == 'studied' and i.get(8) == 'S'
            if i.get(4) not in have: return False
            o.set('v', have[i.get(4)]); return True
        parts = T(); Lua(dict(G, parts=parts, buffer=buf, id_buf=T(), out_buf=T(), STORY='S', vise=T(joaat=lambda s: s, native=T(call=call)), pcall=lambda f, *a: [True, f(*a)])).run(src, 'studied'); return one(parts.get('studied')())
    assert run({'vehicles': 352, 0x2b12592f: 195}) == 157 and run({'vehicles': 352}) is None and run({'vehicles': 1, 0x2b12592f: 2}) is None
    assert 'n = parts.studied() or n' in main and 'of = 281' in (LIB / 'completionist_lines.luau').read_text(encoding='utf-8')
def test_the_menu_says_so():
    main = (LIB.parent / 'completionist.luau').read_text(encoding='utf-8'); a = main.index('function parts.untold('); src = main[a:main.index('\n-- line.part', a)].replace('(l: any, cat: any, n: number?)', '(l, cat, n)')
    parts, found = T(), T(); Lua(dict(G, parts=parts, found=found, F=lambda t, n: t % n)).run(src, 'untold'); f = parts.get('untold')
    cat = T(spots=arr([T(id='a'), T(id='b'), T(id='c')])); l = T(hint='Old.'); found.set('a', True); f(l, cat, 3); assert l.get('hint').startswith('2 more were found before'), l.get('hint')
    cat.set('seen', 1); f(l, cat, 3); assert l.get('hint') == 'Old.'; cat.set('seen', None); cat.set('waiting', True); f(l, cat, 3); assert l.get('hint') == 'Old.'; cat.set('waiting', None); f(l, cat, None); assert l.get('hint') == 'Old.'
for n, f in list(globals().items()):
    if n.startswith('test_'): f(); print('ok', n)
