"""The meteorites' codes: only used while they add up to the game's total, and the two that share a code.
usage: python -X utf8 -I tests/test_meteorites.py"""
import re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from source import whole
from minilua import Lua, Table as T
LIB = HERE.parent / 'scripts/lib'
main = whole(HERE.parent / 'scripts').replace('\t', '    ')
codes = {i: int(c, 0) for i, c in re.findall(r'\["(m-[^"]+)"\] = (0x[0-9a-f]+|\d+)', (LIB / 'leonidacollectibles_codes.luau').read_text(encoding='utf-8'))}
data = (LIB / 'leonidacollectibles_data.luau').read_text(encoding='utf-8'); ids = re.findall(r'\{ "(m-[^"]+)"', data.split('{ id = "meteorite"')[1].split('\n    } }')[0])
TWICE = int(re.search(r'by_id\.meteorite\.twice = \{ \[(0x[0-9a-f]+)\] = true \}', main)[1], 0); PAIR = int(re.search(r'by_id\.meteorite\.pair = (0x[0-9a-f]+)', main)[1], 0)
def arr(l): return T(l)
def cut(head):
    a = main.index(head); return main[a:main.index('\nend\n', a) + 5].replace('(cat: any)', '(cat)').replace(' :: any', '')
ip = lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1))
def prove(found, total=None, size=313):   # found: code -> the game's answer
    said = []; found = found if isinstance(found, dict) else {c: 1 for c in found}; n = sum(found.values()) + (TWICE in found) if total is None else total
    def ask(name, sig, h, *_): return (n if 'NUM_FOUND' in name else size) * (int(h) == 0x6f99fad6) if 'CATEGORY' in name else found.get(int(h), 0)
    both = T(); both.set(TWICE, True)
    cat = T(id='meteorite', live=arr([0x6f99fad6, 0x364e85a0]), spots=arr([T(id=i, key=codes.get(i)) for i in ids]), prove=True, pair=PAIR, twice=both); parts = T()
    Lua(dict(parts=parts, ask=ask, ipairs=ip, log=said.append, math=T(max=max, min=min), string=T(format=lambda f, *a: f % tuple(int(x) if isinstance(x, float) else x for x in a)))).run(cut('function parts.prove('), 'prove'); parts.get('prove')(cat); return cat, said[0]
def pair(*steps):   # each: the game's answer, and the distance to each of the two. Returns which are found, by hand, and with a hint
    now = {}; found, ticked, unsure = T(), T(), T(); spots = [T(id=i, key=PAIR) for i in ('a', 'b')]; cat = T(id='meteorite', pair=PAIR, spots=arr(spots)); lists = T(); lists.set('meteorite', cat); parts = T(unsure=unsure)
    Lua(dict(parts=parts, by_id=lists, ask=lambda *_: now['n'], ipairs=ip, NEAR=60, has_pos=True, share=T(has_pos=True), distance=lambda s: now[s.get('id')], found=found, ticked=ticked, save_ticks=lambda *_: None, log=lambda *_: None, table=T(insert=lambda t, v: t.set(t.n() + 1, v)))).run(cut('function parts.sync_pair('), 'pair'); out = []
    for n, a, b, *hand in steps:
        now.update(n=n, a=a, b=b); [(found.set(i, True), ticked.set(i, True)) for i in hand]; parts.get('sync_pair')(cat)
        out.append((''.join(i for i in 'ab' if found.get(i)), ''.join(i for i in 'ab' if ticked.get(i)), ''.join(s.get('id') for s in spots if s.get('left'))))
    return out
def test_all_have_a_code():
    assert len(ids) == 312 and all(i in codes for i in ids) and len({codes[i] for i in ids}) == 311 and [i for i in ids if codes[i] == PAIR] == ['m--4742--7667', 'm--4630--7694'] and codes['m--8797--6760'] == TWICE == 0xbb37d528
def test_total_adds_up():   # as seen in the game: the pair 0, 1, 2, and the other one two at once
    full = {codes[i]: 1 for i in ids} | {PAIR: 2}; cat, said = prove(full); assert cat.get('proof') is True and "313 by code, the game's total 313, 0 without a known code" in said, said
    for found, total in (({}, 0), ({PAIR: 1}, 1), ({PAIR: 2}, 2), ({TWICE: 1}, 2), ({PAIR: 1, TWICE: 1}, 3)): assert prove(found, total)[0].get('proof') is True and prove(found, total + 1)[0].get('proof') is False, (found, total)
    assert prove({PAIR: 2}, 1)[0].get('proof') is False
def test_pair():
    assert pair((0, 5, 115), (1, 5, 115), (1, 115, 5), (2, 115, 5)) == [('', '', ''), ('a', 'a', ''), ('a', 'a', ''), ('ab', 'a', '')]   # one after the other
    assert pair((0, 115, 5), (1, 115, 5))[1] == ('b', 'b', '')
    assert pair((2, 900, 900)) == [('ab', '', '')]   # both from before the mod
    assert pair((1, 5, 115)) == [('', '', 'ab')] and pair((0, 900, 900), (1, 900, 900))[1] == ('', '', 'ab')   # one, but nobody saw which
    assert pair((1, 900, 900), (1, 900, 900, 'b'), (2, 900, 900))[1:] == [('b', 'b', ''), ('ab', 'b', '')]   # marked by hand
def test_not_linked(): assert 'm--4742--7667' not in (LIB / 'leonidacollectibles_linked.luau').read_text(encoding='utf-8')
def test_safe(): assert '{ "m--8774--6755", -8774.2, -6755.4, -43.2, code = "80085"' in data   # a code of an entry stays hidden until it is asked for
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_'): f(); print('ok  ', n)
