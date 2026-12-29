"""Ticks by hand are compared with the game: only certain entries, only after two times no. usage: test_check.py"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_wide import LIB, T, load, one, vals
def world(ticked, game, uncertain=(), groups=(), lists=None):
    m = load('leonidacollectibles_check'); w = type('W', (), {})(); w.ticked, w.game, w.ready, w.gone = T(**{k: True for k in ticked}), set(game), True, []
    group = lambda s: next((g for g in groups if s.get('id') in g), [s.get('id')])
    def remove(ids, l):
        for i in vals(ids): w.ticked.set(i, None); w.gone.append(i)
    L = T([T(id=k, spots=T([T(id=i) for i in v])) for k, v in (lists or {'card': 'a b c d'.split()}).items()])
    w.still = lambda l, spots: T(**{s.get('id'): True for s in vals(spots) if set(group(s)) & w.game})
    m.get('use')(T(ticked=w.ticked, lists=lambda: L, ready=lambda: w.ready, certain=lambda s: s.get('id') not in uncertain, group=lambda s: T(group(s)), still=lambda *a: w.still(*a), remove=remove))
    def go(sec):
        said = []
        for _ in range(int(sec)):
            r = one(m.get('tick')(1)); r and said.append(r)
        return said
    w.go, w.reset = go, m.get('reset'); return w
def test_two_times_no():
    w = world('abc', 'a', uncertain='c'); assert w.go(12) == [] and not w.gone; assert w.go(25) == [1] and w.gone == ['b'], w.gone; assert w.ticked.get('a') and w.ticked.get('c')
    assert w.go(900) == [], 'nothing left to say'
def test_yes_the_second_time():
    w = world('ab', 'a'); w.go(12); w.game.add('b'); w.go(1000); assert not w.gone
def test_not_ready():
    w = world('ab', 'a'); w.ready = False; w.go(500); assert not w.gone
    w.ready = True; w.go(12); w.ready = False; w.go(20); w.ready = True; w.go(12); assert not w.gone, 'the first no is forgotten with the save'; w.go(30); assert w.gone == ['b']
    w = world('ab', 'a'); w.go(12); w.reset(); w.go(12); assert not w.gone
def test_groups_and_lists():
    w = world('abcd', 'b', groups=['ab', 'cd']); w.go(60); assert w.gone == ['c', 'd']
    w = world('ab', '', lists={'variant': ['a'], 'gym': ['b']}); w.go(900); assert not w.gone, 'what is carried says nothing for certain'
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f): f(); print('ok  ', n)
