"""The question before a tick by hand: the press that asks never answers, and only a new press does.
usage: python -X utf8 -I tests/test_ask.py"""
import re, sys
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from source import whole
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
src = whole(HERE.parent / 'scripts').replace('\t', '    '); code = src[src.index('function parts.ask('):src.index('parts.told_own = {')]
code = re.sub(r'(\w+): (string|boolean|number|\(\) -> \(\))(?=[,)])', r'\1', code); code = re.sub(r'\): boolean', ')', code).replace('a.age += dt', 'a.age = a.age + dt').replace('Input.state.held.accept or 0', 'Input.held_for')
def run(steps):
    now, ticked = {}, []; inp = T(pressed=lambda a: a in now['p']); g = dict(parts=T(), Input=inp); Lua(g).run(code, 'ask'); P = g['parts']
    P.get('ask')('Fox', True, 'Animals', lambda: ticked.append(1)); held = []
    for wait, pressed, long in steps:
        now['p'] = pressed; inp.set('held_for', long); r = P.get('answer')(wait); held.append(r[0] if isinstance(r, list) else r)
    return len(ticked), P.get('asking') is not None, held
assert run([(0.02, {'accept'}, 0)]) == (0, True, [True])                              # the same press
assert run([(0.4, set(), 0), (0.1, {'accept'}, 0.5)])[:2] == (0, True)                # still held: a repeat
assert run([(0.4, set(), 0), (0.02, {'accept'}, 0), (0.02, set(), 0)]) == (1, False, [True, True, False])
assert run([(0.02, {'back'}, 0), (0.4, {'accept'}, 0)]) == (0, False, [True, False])  # cancelled
print('ok   the question before a tick')
