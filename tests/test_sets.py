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
for n, f in list(globals().items()):
    if n.startswith('test_'): f(); print('ok', n)
