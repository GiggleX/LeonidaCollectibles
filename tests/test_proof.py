"""Lists that are only ticked while their marks agree with the game's total. usage: test_proof.py"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_wide import LIB, T, load, one, vals
def world():
    m = load('leonidacollectibles_proof'); stats, goals, log, found = {}, set(), [], T()
    def value(x): return stats.get((x.get(1), x.get(2), x.get(3)), 0)
    def sync(cat, goal=lambda s, g: (s, g) in goals):
        log.clear(); return one(m.get('sync')(T(id=cat), value, goal, found, log.append))
    return m, stats, goals, log, found, sync
TOTAL = 0x5b5eeffe
def test_races():
    m, stats, _, log, found, sync = world(); vc = 0x5d32a699; big = 0xf45d9cda
    stats |= {(0x2984a514, 0xba1e9b50, TOTAL): 3, (0x2984a514, 0xc84cb7ac, TOTAL): 1, (0xd70bb3fc, vc, TOTAL): 2, (0x2984a514, 0x3bc1fa0e, TOTAL): 1, (0xd70bb3fc, big, TOTAL): 2}
    assert sync('race') == 4; assert found.get('race-ba1e9b50') and found.get('race-c84cb7ac') and not found.get('race-3bc1fa0e')   # one series agrees, the other doesn't
    assert any("don't agree" in l and 'Thrillbilly' in l for l in log) and vals(m.get('odd')('race') if not isinstance(m.get('odd')('race'), list) else m.get('odd')('race')[0]) == ['Thrillbilly Mud Club']
    ticks = lambda i: one(m.get('ticks')(T(id=i, cat=T(id='race')))); assert ticks('race-ba1e9b50') and not ticks('race-3bc1fa0e')
    sync('race'); assert not log, 'said once'; m.get('reset')(); assert not ticks('race-ba1e9b50')
def test_challenges():
    m, stats, goals, log, found, sync = world(); s = 0xf5d004cf; asked = []
    assert sync('challenge', lambda a, b: asked.append(a)) == 0 and not asked, 'nothing done: nothing asked'
    stats[(0xa1a4b648, s, TOTAL)] = 1; goals.add((s, 0x726a4cf5)); assert sync('challenge') == 1 and found.get('challenge-726a4cf5')
    m, stats, goals, log, found, sync = world(); stats[(0xa1a4b648, s, TOTAL)] = 2; sync('challenge', lambda a, b: None); assert not found.d, 'the call fails: only the total'
    sync('challenge', lambda a, b: True); assert not found.d, 'yes to everything: more than the total'
def test_owners():
    _, stats, _, _, found, sync = world(); stats |= {(0xd7a1767d, 0, 0xc8a2cac4): 1, (0x40af8eca, 0, 0xe92206e3): 1}; sync('videogame'); assert found.get('videogame-c8a2cac4')
    stats |= {(0x66593d26, 0x61e99a44, TOTAL): 1, (0x61f97681, 0, TOTAL): 1}; sync('bottle'); assert found.get('bottle-4') and not found.get('bottle-1')
    stats |= {(0x68ea5b9f, 0xb7b737ec, TOTAL): 1}; sync('pool'); assert not found.get('pool--6372-3572'), 'a mark the total knows nothing of'
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f): f(); print('ok  ', n)
