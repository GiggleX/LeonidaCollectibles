"""Manual Ticks: what can't be ticked by hand while the setting is off. Runs the functions out of the built script.
usage: python -X utf8 -I tests/test_manual.py"""
import re, sys
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from source import whole
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T
def one(r): return r[0] if isinstance(r, list) else r
src = whole(HERE.parent / 'scripts').replace('\t', '    ')
i = src.index('function parts.mark(s: Spot)'); code = src[i:src.index('\nend\n', src.index('function parts.locked')) + 5]
code = re.sub(r'\(s: (?:any|Spot)\)', '(s)', re.sub(r'\): (?:string\?|boolean)', ')', code)).replace('local own: any', 'local own').replace('(s :: any)', 's')
def world(manual=False, recorded=True, read=True, ticked=(), found=(), unsure=(), sure=False, likely=False):
    p = T(linked=T(loose=T(), group=lambda i: T(['w1', 'w2']) if i in ('w1', 'w2') else None), unsure=T(**{i: True for i in unsure}), is_read=lambda i: read, recorded=lambda s: recorded, missed=T(certain=lambda s: sure, unsure=lambda s: likely))
    g = dict(parts=p, set=T(manual=manual), ticked=T(**{i: True for i in ticked}), found=T(**{i: True for i in found}), string=T(gmatch=lambda s, p: iter([[w] for w in re.findall(r'[A-Za-z]+' if '%a' in p else r'\S+', s)])), ipairs=lambda t: iter([[k, t.get(k)] for k in range(1, t.n() + 1)]))
    Lua(g).run(code, 'manual'); return lambda f, s: one(p.get(f)(s))
S = lambda i='f1', c='flamingo', **k: T(id=i, cat=T(id=c, waiting=k.pop('waiting', None)), **k)
def test_locked():
    w = world(); assert w('locked', S()) is True and w('mark', S()) == 'auto'
    for c in ('scoop', 'wyman', 'bottle', 'safe', 'egg', 'towatm', 'arcade', 'book'): assert w('locked', S(c=c)) is False and w('mark', S(c=c)) is None, c
    assert world(manual=True)('locked', S()) is False and world(recorded=False)('locked', S()) is False and world(read=False)('locked', S()) is False
    assert w('locked', S(waiting=True)) is False and world(unsure=['f1'])('locked', S()) is False and not any(w('locked', S(**{k: True})) for k in ('shop', 'garment', 'mission'))
def test_shut():   # tracked, but nobody compared all of them: no new marks, and those from before are left alone
    w = world()
    for c in 'doubloon ocio vehicle stickup trial range drone videogame art tag deck kitty playlist billboard'.split(): assert w('locked', S(c=c)) is True and w('mark', S(c=c)) == 'auto' and w('certain', S(c=c)) is False, c
    for i, c in (('r--6190-4528', 'stickup'), ('r-1942-1311', 'stickup')): assert w('locked', S(i, c)) is False and w('mark', S(i, c)) is None, i
    w = world(ticked=['f1'], found=['f1']); assert w('locked', S(c='vehicle')) is False and w('mark', S(c='vehicle')) == 'hand'
    assert world(manual=True)('locked', S(c='art')) is False and world(recorded=False)('locked', S(c='art')) is False and world()('locked', S(c='videogame', waiting=True)) is False
def test_ticks_stay_removable():   # one made by hand, also at another place of the same thing
    w = world(ticked=['f1', 'w2'], found=['f1', 'w1', 'w2']); assert w('locked', S()) is False and w('mark', S()) == 'hand' and w('locked', S('w1', 'watch')) is False
def test_missables():
    assert world(sure=True)('locked', S(what='x')) is True and world()('locked', S(what='x')) is False
    w = world(likely=True, found=['f1']); assert w('mark', S(what='x')) == 'hand' and w('locked', S(what='x')) is False
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f): f(); print('ok  ', n)
