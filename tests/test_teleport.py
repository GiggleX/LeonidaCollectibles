"""The teleport and its net: who falls through the ground at a place goes back. And no place of ours has a height that says nothing.
usage: python -X utf8 -I tests/test_teleport.py"""
import re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua
from test_wide import T, base, one
SRC = (HERE.parent / 'scripts/lib/leonidacollectibles_teleport.luau').read_text(encoding='utf-8'); CODE = re.sub(r'(?ms)^local function (?:call|yes)\(name.*?^end\n', '', SRC); assert CODE.count('...') == 0   # those two take any number of values, which minilua can't
class Game:
    """One player. floor: how high the ground is here (None: none), by the place asked for. water: below this height the fall is slow."""
    def __init__(self, floor, water=None, car=False, mission=False):
        self.at, self.v, self.frozen, self.floor, self.water, self.car, self.mission, self.log, self.loaded = [100.0, 200.0, 31.0], 0.0, False, floor, water, car, mission, [], True; self.side = 0; self.up = 0
        G = base(); G.update(vise=T(native=T(handle_valid=lambda h: bool(h)), gameui=T(mission_flag=lambda: self.mission)), yes=lambda n, how, *a: self.call(n, how, *a) is True)
        G['call'] = lambda n, how, *a: (lambda r: [True, *r] if isinstance(r, tuple) else [True, r])(self.call(n, how, *a)); G['pcall'] = lambda f, *a: [True, one(f(*a))]; self.t = one(Lua(G).run(CODE, 'teleport'))
    def call(self, name, how, *a):
        n = name.split('::')[1]
        if n == 'PLAYER_PED_ID': return 7
        if n == 'GET_VEHICLE_PED_IS_USING': return 9 if self.car else 0
        if n == 'DOES_ENTITY_EXIST': return True
        if n == 'GET_ENTITY_COORDS': return tuple(self.at)
        if n == 'FREEZE_ENTITY_POSITION': self.frozen = a[1]; self.v = 0 if a[1] else self.v
        if n == 'SET_ENTITY_COORDS_NO_OFFSET': self.at = list(a[1:4]); self.sets = getattr(self, 'sets', 0) + 1
        if n in ('LOAD_SCENE_START_SPHERE', 'IS_LOAD_SCENE_LOADED', 'HAS_COLLISION_LOADED_AROUND_POSITION'): return self.loaded if n[0] == 'H' else True
        return False
    def go(self, x, y, z): self.x = x; return one(self.t.get('go')(x, y, z, lambda there, how=None: self.log.append((there, how))))
    def run(self, seconds, dt=1 / 60):
        for _ in range(int(seconds / dt)):
            self.t.get('tick')(dt)
            if self.frozen: continue
            here = abs(self.at[0] - self.x) < 50; ground = (self.floor if here else 30.0); wet = self.water is not None and here and self.at[2] < self.water
            if self.up: self.v, self.up = -self.up, 0
            self.v = min(self.v + 9.8 * dt, 1.5) if wet else self.v + 9.8 * dt; self.at[2] -= self.v * dt; self.at[0] += self.side * dt
            if ground is not None and self.at[2] <= ground + 1 and self.at[2] > ground - .5: self.at[2] = ground + 1; self.v = 0
    def ends(self): return [(t, h if h in (None, True) else 'fell') for t, h in self.log]
def test_lands():
    g = Game(3.5); assert g.go(-2491.3, -90.2, 3.5) is None and g.t.get('busy'); g.run(6); assert g.ends() == [(True, None)] and abs(g.at[2] - 4.5) < .01 and g.sets == 1 and not g.frozen and not g.t.get('busy'), (g.log, g.at)
    g = Game(3.5); g.go(500, 0, 5.4); g.run(6); assert g.ends() == [(True, None)], g.log   # two metres too high: a small drop
def test_below_the_ground():   # what the live test of 30 December found at the hangar: put at -0.5, and nothing there
    g = Game(None); g.go(-2491.3, -90.2, -1.5); g.run(8); e = g.ends(); assert e[-1] == (True, True) and (False, 'fell') in e and g.sets == 2 and not g.frozen and not g.t.get('busy'), (g.log, g.at)
    assert abs(g.at[0] - 100) < .01 and abs(g.at[2] - 31) < .2; fell = next(h for t, h in g.log if h not in (None, True)); assert 3 < fell < 5, fell
    for z in 0, 2.5, 3.5, 7.2, 9.9, 10.1, 23.5:   # no ground at a height that looks right: caught as well, near the sea a little later
        g = Game(None); g.go(500, 0, z); g.run(8); fell = [h for t, h in g.log if h not in (None, True)]; assert g.ends()[-1] == (True, True) and abs(g.at[2] - 31) < .2 and len(fell) == 1 and 3 < fell[0] < (z + 5 if z < 10 else 5), (z, g.log)
    g = Game(None); g.go(-2491.3, -90.2, -1.5); g.run(2); g.loaded = False; g.run(8); assert g.ends()[-1] == (True, True) and abs(g.at[2] - 31) < .2, (g.log, g.at)   # the old place does not load again: back all the same
def test_leaves_alone():   # water, walking off an edge, a jump, a vehicle, a mission that begins
    g = Game(None, water=2.0); g.go(500, 0, 0); g.run(6); assert g.ends() == [(True, None)] and g.sets == 1, g.log
    g = Game(None, water=2.0); g.go(500, 0, -28); g.run(6); assert g.ends() == [(True, None)] and g.sets == 1, g.log
    g = Game(None); g.side = 5; g.go(500, 0, 10); g.run(3); assert g.ends() == [(True, None)] and g.sets == 1, g.log
    g = Game(3.5); g.go(500, 0, 3.5); g.run(1); g.up = 5; g.run(4); assert g.ends() == [(True, None)] and g.sets == 1, g.log
    for z in 2.2, 2.5, 4.9, 7.2, 9.9:   # the boats at their docks, with the heights the mod has: they are too high, and the water is at 0
        g = Game(None, water=0.0); g.go(500, 0, z); g.run(6); assert g.ends() == [(True, None)] and g.sets == 1, (z, g.log)
    g = Game(None, car=True); g.go(500, 0, 3.5); g.run(4); assert g.ends() == [(True, None)] and g.sets == 1, g.log
    g = Game(None); g.go(500, 0, 3.5); g.run(.6); g.mission = True; g.run(4); assert g.sets == 1, g.log
    g = Game(3.5, mission=True); assert g.go(500, 0, 3.5) == 'Not during a mission.'
def test_later_and_again():   # a fall long after is the player's own; a second teleport while the first is watched
    g = Game(3.5); g.go(500, 0, 3.5); g.run(5); g.floor = None; g.run(3); assert g.sets == 1 and g.ends() == [(True, None)], g.log
    g = Game(3.5); g.go(500, 0, 3.5); g.run(1.5); assert not g.t.get('busy'); g.go(900, 0, 3.5); g.run(5); assert g.ends() == [(True, None)] * 2 and g.sets == 2, g.log
def test_heights():   # nothing we added is at 0 or below, and unknown heights elsewhere have one for the teleport where a place close by has it
    t = (HERE.parent / 'scripts/lib/leonidacollectibles_added.luau').read_text(encoding='utf-8'); z = {i: float(h) for i, h in re.findall(r'(?m)^(?:\["|\{ ")([^"]+)"(?:\] = \{|,) -?[\d.]+, -?[\d.]+, (-?[\d.]+)', t)}
    assert len(z) > 150 and not [i for i, h in z.items() if h <= 0], [i for i, h in z.items() if h <= 0]; assert z['k-712b218c'] == z['k-1cbc0434'] == z['k-e4a8586c'] == 3.5
    h = dict(re.findall(r'\["([^"]+)"\] = ([\d.]+)', re.search(r'(?m)^heights = .*$', t)[0])); assert len(h) > 150 and all(float(v) > 0 for v in h.values()) and float(h['r-a1eac464']) > 20
def test_whale():   # the meteorite in it only comes when the player arrives from outside the whale's zone of 210 m
    main = (HERE.parent / 'scripts/leonidacollectibles.luau').read_text(encoding='utf-8'); lib = (HERE.parent / 'scripts/lib/leonidacollectibles_teleport.luau').read_text(encoding='utf-8'); assert 'parts.teleport.land[s.id]' in main
    x, y, z = map(float, re.search(r'\["m--7220-1467"\] = \{ (\S+), (\S+), (\S+) \}', lib).groups()); assert 230 < ((x + 7219.9) ** 2 + (y - 1467.3) ** 2) ** .5 < 300 and z > 1
if __name__ == '__main__':
    bad = 0
    for n, f in list(globals().items()):
        if n.startswith('test_'):
            try: f(); print('ok  ', n)
            except Exception as e: bad = 1; print('FAIL', n, type(e).__name__, e)
    sys.exit(bad)
