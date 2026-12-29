"""One press is one step, and the game gets no button of the open menu. usage: python -X utf8 -I tests/test_buttons.py"""
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); sys.argv = sys.argv[:1]
from test_wide import T, load, one, vals, base
import test_wide as W
class World:   # the controller, what the game says about it, and a menu that reads both like VISE's kit
    def __init__(w):
        w.pad, w.game, w.keys, w.calls, w.steps, w.log = set(), set(), set(), [], [], []; tab = base()['table']; tab.set('clone', copy)
        w.b = load('leonidacollectibles_buttons', table=tab, vise=T(joaat=lambda n: n, input=T(pad_is_down=lambda n: n in w.pad, pad_axis=lambda n: 0.0, is_down=lambda k: k in w.keys)))
        w.s = T(held=T(), next_repeat=T(), pressed=T(), device='pad'); w.r = T()
        for a in ('up', 'down', 'left', 'right', 'accept', 'back'): w.r.set(a, lambda a=a: a in w.game)
        w.r.set('show', lambda: 'show' in w.game); names = lambda *a: T(list(a))
        w.b.get('use')(T(busy=lambda: False, Input=T(state=w.s), call=lambda *a: w.calls.append(a[2:]), log=w.log.append, foot=names('INPUT_JUMP', 'INPUT_VEH_BRAKE'), car=names('INPUT_VEH_HORN'), read=T(down='INPUT_REVEAL_HUD', accept='INPUT_FRONTEND_ACCEPT'), wide=names('INPUT_AIM'), probe=names('INPUT_ENTER', 'INPUT_FRONTEND_PAUSE')))
        w.b.get('gate')(w.r, lambda a: 'Y' if a == 'show' else None)
    def tick(w, dt=0.016):
        def poll(dt):
            for a in ('up', 'down', 'left', 'right', 'accept', 'back'):
                w.s.get('pressed').set(a, None); h = w.s.get('held').get(a)
                if not one(w.r.get(a)()): w.s.get('held').set(a, None); w.s.get('next_repeat').set(a, None)
                elif h is None: w.s.get('held').set(a, 0.0); w.s.get('next_repeat').set(a, 0.38); w.s.get('pressed').set(a, True)
                else:
                    w.s.get('held').set(a, h + dt)
                    if h + dt >= w.s.get('next_repeat').get(a): w.s.get('next_repeat').set(a, h + dt + 0.085); w.s.get('pressed').set(a, True)
        w.b.get('poll')(poll, dt); w.steps += [a for a in ('up', 'down', 'left', 'right', 'accept', 'back') if w.s.get('pressed').get(a)]
    def run(w, n, dt=0.016): [w.tick(dt) for _ in range(n)]; s, w.steps = w.steps, []; return s
def copy(t):
    n = T()
    for k, v in t.d.items(): n.set(k, v)
    return n
def test_the_game_is_late():   # the game's own name for the button follows a few frames after, and ends later
    for lag in range(1, 6):
        for way, pad in (('down', 'DPAD_DOWN'), ('up', 'DPAD_UP'), ('left', 'DPAD_LEFT'), ('right', 'DPAD_RIGHT')):
            w = World(); n = 0
            for _ in range(5):
                w.pad = {pad}; n += len(w.run(lag)); w.game = {way}; n += len(w.run(4)); w.pad = set(); n += len(w.run(lag)); w.game = set(); n += len(w.run(1)); w.game = {way}; n += len(w.run(2)); w.game = set(); n += len(w.run(6))
            assert n == 5, (lag, way, n)
def test_slow_frames_and_gaps():
    w = World(); w.pad = {'DPAD_DOWN'}; assert w.run(1) == ['down'] and w.run(3, 0.3) == []; w.pad = set(); w.run(5)   # a slow frame is not a held button
    w.pad = {'DPAD_DOWN'}; assert w.run(2) == ['down']; w.pad = set(); assert w.run(2) == []; w.pad = {'DPAD_DOWN'}; assert w.run(3) == []; w.pad = set(); w.run(6); w.pad = {'DPAD_DOWN'}; assert w.run(1) == ['down']   # a gap of a moment, and a real second press
    assert len(w.run(60)) >= 5   # holding goes on
def test_a_pad_only_the_game_sees():
    w = World(); w.game = {'down'}; assert w.run(3) == ['down'] and not w.b.get('sees'); w.game = set(); w.run(5)
    w.pad = {'DPAD_DOWN'}; assert w.run(2) == ['down'] and w.b.get('sees'); w.pad = set(); w.run(8); w.game = {'down'}; w.run(40); assert not w.b.get('sees')   # VISE lost it: after a moment the game is asked again
def held(w): s = {(int(a[0]), a[1]) for a in w.calls}; w.calls = []; return s
def test_block():
    w = World(); w.pad = {'DPAD_DOWN'}; w.run(1); w.b.get('block')(); h = held(w)
    for n in ('INPUT_JUMP', 'INPUT_VEH_HORN', 'INPUT_REVEAL_HUD', 'INPUT_FRONTEND_ACCEPT', 'INPUT_AIM', 'INPUT_ENTER', 'INPUT_PHONE'): assert (0, n) in h and (2, n) in h, n
    assert not any(n in ('INPUT_FRONTEND_PAUSE', 'INPUT_VEH_BRAKE') for _, n in h)
    w = World(); w.b.get('block')(); h = held(w); assert (0, 'INPUT_JUMP') in h and (0, 'INPUT_REVEAL_HUD') not in h   # still needed to read that controller
def test_after_closing():
    w = World(); w.pad = {'B'}; w.run(1); after = lambda open: w.b.get('after')(open, T(['F3'])); after(True); after(False); assert (0, 'INPUT_JUMP') in held(w)
    for _ in range(20): after(False); assert held(w)
    w.pad = set(); after(False); after(False); after(False); held(w); after(False); after(False); assert not held(w)
    after(True); w.pad = {'B'}; after(False); w.pad = {'A'}; [after(False) for _ in range(5)]; held(w); after(False); assert not held(w)   # A, pressed after it closed, is the game's
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_'): f(); print('ok  ', n)
