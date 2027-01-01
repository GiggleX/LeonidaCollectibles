"""A route to an area, and a marker with the waypoint on top of it. Runs parts.still and split.at out of the scripts.
usage: python -X utf8 tests/test_destination.py"""
import math, re, struct, sys
import pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from source import whole
from minilua import Lua, Table as T
S = pathlib.Path(__file__).resolve().parent.parent / 'scripts'
one = lambda r: r[0] if isinstance(r, list) else r
def plain(code):   # without types
    code = re.sub(r'(\w): any\b', r'\1', re.sub(r'\): (?:any|number)\n', ')\n', code)); return re.sub(r'(\w): number\b', r'\1', code).replace('return if parts.inside then d else math.max(0, d - r)', 'return parts.inside and d or math.max(0, d - r)')
def test_still():   # the distance to the area that was picked, not to the closest one
    src = whole(S).replace('\t', '    '); at = src.index('function parts.still(s: any)'); code = plain(src[at:src.index('local function drop_target()', at)]).replace('for i = 1, #all, 4 do', 'for i = 1, all_n(all), 4 do')
    parts, share = T(pack=T(list=lambda a: a), inside=False), T(px=0.0, py=0.0)
    Lua(dict(parts=parts, share=share, px=0.0, py=0.0, distance=lambda s: 5.0, all_n=lambda t: t.n(), math=T(sqrt=math.sqrt, max=max))).run(code, 'still'); still = lambda s: one(parts.get('still')(s))
    areas = T([10.0, 0.0, 0.0, 100.0, 3000.0, 4000.0, 0.0, 200.0])
    assert still(T(x=3000.0, y=4000.0, areas=areas)) == 4800 and still(T(x=10.0, y=0.0, areas=areas)) == 0 and still(T(x=1.0, y=1.0)) == 5
    parts.set('inside', True); assert still(T(x=10.0, y=0.0, areas=areas)) == 10   # who starts in it goes to its middle
def test_two_markers():   # the waypoint's marker and ours, asked for in turn on every frame: each stays the same table, so that the second press counts
    t = (S / 'lib/leonidacollectibles_split.luau').read_text(encoding='utf-8'); a = t.index('function split.at(id'); code = plain(t[a:t.index('local function each(', a)])
    split, spot = T(), T(name='Place', cat=T()); block = T(); block.set('s', T(spots=T([spot])))
    def read(at, n): return struct.pack('<I', 2) if n == 4 else struct.pack('<Iiiii', 7 + (at - 100) // 20, 0, 0, 0, 1)
    g = dict(split=split, on=True, last=None, other=None, CROWD=T(row=lambda i: i - 6 if i in (7, 8) else None), table_at=lambda: 1, head_v=2, at_table=0, ENTRIES=100, entry_of=lambda p: [block, 1], host=T(read=read, where=lambda s, i: [1.0, 2.0]),
             buffer=T(readu32=lambda b, o: struct.unpack_from('<I', b, o)[0], readi32=lambda b, o: struct.unpack_from('<i', b, o)[0]))
    for k in ('last', 'other'): g.pop(k)
    Lua(g).run('local last, other = nil, nil\n' + code, 'at'); at = lambda i: one(split.get('at')(i)); ours = at(7); assert ours.get('spot') is spot
    for _ in range(3): assert at(99) is False and at(7) is ours
    b = at(8); assert b is not ours and at(7) is ours and at(8) is b
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_'): f(); print('ok  ', n)
