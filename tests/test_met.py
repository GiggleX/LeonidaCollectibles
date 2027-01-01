"""Random events by family, read from the game's table: nothing is used when it can't be right. parts.MET turns it on. usage: test_met.py"""
import re, struct, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
LIB = HERE.parent / 'scripts/lib'; SRC = (LIB / 'leonidacollectibles_met.luau').read_text(encoding='utf-8'); BASE, AT = 0x140000000, 0x30000000
pattern = lambda p: re.compile(p.replace('%S', r'\S').replace('%x', '[0-9a-fA-F]'))
def mod():
    G = dict(buffer=T(readu32=lambda b, o: struct.unpack_from('<I', b, int(o))[0], readu8=lambda b, o: b[int(o)]), math=T(min=min), pairs=lambda t: iter([[k, v] for k, v in list(t.d.items())]), ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)),
             bit32=T(band=lambda a, b: int(a) & int(b)), table=T(insert=lambda t, v: t.set(t.n() + 1, v)), tonumber=lambda s, b=10: int(s, int(b)), string=T(find=lambda s, p, i=1, plain=None: s.find(p) + 1 or None, gmatch=lambda s, p: iter([[m] for m in pattern(p).findall(s)]), match=lambda s, p: pattern(p).match(s)[0], sub=lambda s, a, b=None: s[int(a) - 1:b]))
    return Lua(G).run(SRC, 'met')[0]
def table(groups, entries, wrong=False):   # as the game does it: from the first group of a family on, the next one with room
    slots = [[None] * 16 for _ in range(groups)]
    for f, close, joined in entries:
        g = (f >> 7) & (groups - 1)
        while None not in slots[g]: g = (g + 1) % groups
        slots[g][slots[g].index(None)] = f, close, joined
    return b''.join(bytes(0x80 if s is None else (s[0] & 127) ^ wrong for s in row) + b''.join(struct.pack('<I4B', *(s or (0, 0, 0)), 0, 0) for s in row) for row in slots)
def read(data, head): return lambda at, n: struct.pack('<IIQ', *head) if int(at) == BASE + 0xA922EE0 else data[int(at) - AT:int(at) - AT + int(n)] if n <= 4096 else 1 / 0
FAM = [0x2106b619, 0xf37467e0, 0x8d822471] + [(i * 0x9e3779b1) & 0xffffffff for i in range(1, 300)]
def test_reads():
    for groups in (32, 64, 128):
        m, logs = mod(), []; rows = [(f, 3, 1 if i in (0, 2) else 0) for i, f in enumerate(FAM)]; data = table(groups, rows); got = m.get('read')(read(data, (groups, len(rows), AT)), BASE, logs.append); got = got[0] if isinstance(got, list) else got
        assert got.d == {0x2106b619: 1, 0x8d822471: 1}, got.d
        found = T(); cat = T(spots=T([T(id='ev-broken-down-car'), T(id='ev-missing-wife'), T(id='ev-hunting-accident')])); n = m.get('sync')(cat, got, found); assert found.d == {'ev-broken-down-car': True, 'ev-hunting-accident': True} and (n[0] if isinstance(n, list) else n) == 2   # close to one is not enough
def test_never_guesses():
    one = lambda v: v[0] if isinstance(v, list) else v; rows = [(f, 1, 1) for f in FAM[:20]]; data = table(4, rows)
    for head, wrong, stops in (((3, 20, AT), False, True), ((4, 90, AT), False, True), ((4, 20, 16), False, True), ((4, 20, AT), True, True), ((4, 21, AT), False, False), ((2048, 20, AT), False, True)):
        m, logs = mod(), []; assert one(m.get('read')(read(table(4, rows, wrong), head), BASE, logs.append)) is None, head; assert one(m.get('stopped')()) is stops and len(logs) == stops, head; assert one(m.get('sync')(T(), None, T())) is None
    m = mod(); asked = []; assert one(m.get('read')(lambda *a: asked.append(a), None, print)) is None and not asked   # another build: nothing is read
    assert one(mod().get('read')(read(data, (0, 0, 0)), BASE, print)).d == {}   # a new game
def test_taken_back():   # what the player takes back stays off; a weak match says so until the player marks it
    one = lambda v: v[0] if isinstance(v, list) else v; m = mod(); weak = [l.split()[0] for l in SRC.split('[[\n')[1].split('\n]]')[0].split('\n') if ' ? ' in l]; assert 'ev-aura-reader' in weak and 'ev-broken-down-car' not in weak and not [i for i in weak if i.startswith('egg-')] and len(weak) == 12, weak
    fam = {l.split()[0]: int(l.split()[-1], 16) for l in SRC.split('[[\n')[1].split('\n]]')[0].split('\n')}; i, sure = 'ev-aura-reader', 'ev-missing-wife'; found, ticked = T(), T(); cat = T(spots=T([T(id=i), T(id=sure)])); got = T(); got.set(fam[i], 1); got.set(fam[sure], 2)
    assert one(m.get('sync')(cat, got, found)) == 2 and one(m.get('unsure')(i, found, ticked)) is True and not one(m.get('unsure')(sure, found, ticked))
    found.set(i, None); m.get('by_hand')(i, False, found, ticked); assert ticked.get('met:not-' + i) is True and one(m.get('sync')(cat, got, found)) == 0 and not found.get(i)
    found.set(i, True); ticked.set(i, True); m.get('by_hand')(i, True, found, ticked); assert ticked.get('met:not-' + i) is None and not one(m.get('unsure')(i, found, ticked)); m.get('by_hand')('ev-nothing', False, found, ticked); assert ticked.get('met:not-ev-nothing') is None
def test_on():
    main = (HERE.parent / 'scripts/leonidacollectibles.luau').read_text(encoding='utf-8'); assert main.count('parts.MET = true') == 1 and 'parts.MET = false' not in main
    lines = SRC.split('[[\n')[1].split('\n]]')[0].split('\n'); ids = {l.split()[0] for l in lines}; have = (LIB / 'leonidacollectibles_entries_3.luau').read_text(encoding='utf-8'); assert len(lines) == len(ids) and sum(i.startswith('ev-') for i in ids) == 100 and not [i for i in ids if i not in have]
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f): f(); print('ok  ', n)
