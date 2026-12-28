"""The menu's keys with a tool that presses controller buttons for them: Q also comes as RB. Runs the built code on a small copy of ui_kit_input's poll.
usage: python -X utf8 -I tests/test_keys.py"""
import re, sys
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from source import whole
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T, LuaError
src = whole(HERE.parent / 'scripts').replace('\t', '    ')
code = src[src.index('    local MENU_KEYS'):]; code = code[:code.index('\nend\n')]
code = re.sub(r'    parts\.buttons\.use\(.*\)\n', '', code)
for a, b in ((': { [string]: string }', ''), (': { [string]: boolean }', ''), ('(dt: number)', '(dt)'), ('since += dt', 'since = since + dt')): code = code.replace(a, b)
KEY = dict(tab_left='Q', tab_right='E', left='LEFT', right='RIGHT', back='BACK', accept='RETURN')
def world(patched=True):
    keys, pad, held = set(), set(), set(); state = T(keyboard_on=True, pressed=T())
    def poll(dt):
        for a in list(state.get('pressed').d): state.get('pressed').set(a, None)
        for a, k in KEY.items():
            on = k in keys or a in pad
            if on and a not in held: state.get('pressed').set(a, True)
            (held.add if on else held.discard)(a)
    I = T(state=state, poll=poll)
    def pcall(f, *a): return [True, f(*a)]
    if patched: Lua(dict(Input=I, vise=T(input=T(is_down=lambda k: k in keys)), parts=T(use_keys=lambda: None, buttons=T(use=lambda w: None, poll=lambda f, dt: f(dt)), binds=T(listen=T())), pcall=pcall, pairs=lambda t: iter([[k, v] for k, v in list(t.d.items())]), table=T(clone=lambda t: T(**t.d)))).run(code, 'keys')
    def tap(key, button, late, long):   # the button comes late ticks after the key and stays as long
        got = []
        for i in range(40):
            keys.clear(); pad.clear()
            if i < long: keys.add(key)
            if button and late <= i < late + long: pad.add(button)
            I.get('poll')(1 / 30); got += [a for a, v in state.get('pressed').d.items() if v]
        return got
    return tap, pad, I, state
assert world(False)[0]('Q', 'tab_right', 1, 3) == ['tab_left', 'tab_right'], 'the bug'
for late in (0, 1, 2, 4):
    for long in (1, 3, 5):
        for key, button, want in (('Q', 'tab_right', 'tab_left'), ('E', 'tab_left', 'tab_right'), ('E', 'right', 'tab_right'), ('LEFT', 'right', 'left'), ('RIGHT', 'back', 'right')):
            if late <= long: assert world()[0](key, button, late, long) == [want], (key, button, late, long, world()[0](key, button, late, long))
tap, pad, I, state = world(); [I.get('poll')(0.1) for _ in range(5)]; pad.add('tab_right'); I.get('poll')(0.03); assert state.get('pressed').get('tab_right') is True, 'the controller alone'
print('ok   keys')
