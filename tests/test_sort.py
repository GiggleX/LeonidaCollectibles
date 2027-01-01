"""The order of a subcategory: names are made ready over several ticks, equal ones stay the closest first. usage: test_sort.py"""
import re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
from test_linked import D
from test_wide import base
LIB = HERE.parent / 'scripts/lib'; vals = lambda t: [t.get(i) for i in range(1, t.n() + 1)]; one = lambda v: v[0] if isinstance(v, list) else v
def mod():
    x = (LIB / 'leonidacollectibles_sort.luau').read_text(encoding='utf-8'); G = base(); G['math'].set('min', min); G['require'] = lambda n: T(plain=lambda s: s.lower().replace('é', 'e'))
    G['string'].set('rep', lambda s, n: s * max(0, int(n))); G['string'].set('gsub', lambda s, p, f: [re.sub(r'\d+', lambda m: one(f(m[0])), s), 1]); G['string'].set('find', lambda s, p, i=1, plain=None: (lambda m: m and [m.start() + 1, m.end()])(re.search(r'\d', s)))
    G['table'].set('sort', lambda t, f=None: [t.set(i + 1, v) for i, v in enumerate(sorted(vals(t)))])
    for t in ('({ [string]: number }, number)', '{ [string]: string }', '{ [any]: string }', '{ [string]: number }', '{ string }', '{ number }', '{ any }', '(string) -> string', 'boolean', 'string?', 'string', 'number', 'any'):   # its types
        x = re.sub(r'(?<=[\w)]): ' + re.escape(t) + r'(?=[,)\n ])', '', x)
    return one(Lua(G).run(x, 'sort'))
def test_named():
    m = mod(); names = ['Été 10', 'Ete 2', 'b', 'A', 'b'] + [f'n {i}' for i in range(300, 0, -1)]; spots = [T(id=f's{i}', name=n) for i, n in enumerate(names)]; cat = T(id='x', spots=T(spots)); l = T(list(reversed(spots)))
    assert one(m.get('named')(l, cat)) is False and vals(l) == list(reversed(spots)); n = 0
    while not one(m.get('prepare')(cat)): n += 1; assert n < 20
    assert n >= 6 and one(m.get('named')(l, cat)) is True; got = [s.get('name') for s in vals(l)]; assert got[:5] == ['A', 'b', 'b', 'Ete 2', 'Été 10'] and got[5:8] == ['n 1', 'n 2', 'n 3'] and len(got) == 305, got[:9]
    assert [s.get('id') for s in vals(l)][1:3] == ['s4', 's2']   # as they came: the closest first
    few = T([spots[3], spots[0]]); assert one(m.get('named')(few, cat)) and vals(few) == [spots[3], spots[0]]; l.set(306, T(id='new', name='c')); assert one(m.get('named')(l, cat)) is False   # another one came: once more
    m.get('rest')(); assert one(m.get('named')(few, cat)) is False
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f): f(); print('ok  ', n)
