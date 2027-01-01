"""Names that stand out in a text, *like this*: the real functions of leonidacollectibles_letters."""
from pathlib import Path
import re, sys
sys.path.insert(0, str(Path(__file__).resolve().parent)); sys.dont_write_bytecode = True   # -I leaves this folder out
from minilua import Lua, Table, STAND_INS
from test_clothes import base, one
LIB = Path(__file__).resolve().parent.parent / 'scripts/lib'
t = (LIB / 'leonidacollectibles_letters.luau').read_text(encoding='utf-8')
t = t[t.index('-- Names that stand out'):t.index('function letters.pieces(text)')]
G = base()
def gsub(s, p, r):   # the one pattern of these functions
    assert p == r'%*([^%s%*][^%*]*)%*'; return list(re.subn(r'\*([^\s*][^*]*)\*', lambda m: one(r(m[1])), s))
def find(s, p, at=1, plain=None):
    if plain: return (s.find(p, int(at) - 1) + 1) or None
    assert p in ('[\1\2]', '[`\1\2]'); m = re.compile(p).search(s, int(at) - 1); return m and m.start() + 1
G.get('string').set('gsub', gsub); G.get('string').set('find', find)
L = one(Lua(G).run('local letters = {}\n' + t + '\nreturn letters', 'letters'))
S = STAND_INS['leonidacollectibles_letters']
def parts(v, line): out = []; v.get('parts')(line, lambda part, how=None: out.append((part, how))); return out
for v in (L, S):   # the stand-in of the other tests does the same
    assert one(v.get('bold')('Finish *Spin on This* first.')) == 'Finish \1Spin on This\2 first.'
    assert one(v.get('plainly')('Get *GTA+* or the *Ultimate Edition*.')) == 'Get GTA+ or the Ultimate Edition.'
    for same in ('Code: ****.', 'no names', '2 * 3 * 4'): assert one(v.get('bold')(same)) == same == one(v.get('plainly')(same)), same
    assert list(v.get('broken')('Finish \1Spin on', 'This\2')) == ['Finish \1Spin on\2', '\1This\2']
    assert list(v.get('broken')('Finish \1Spin\2', 'on')) == ['Finish \1Spin\2', 'on']
    assert parts(v, 'Press `X` at \1Spin on This\2.') == [('Press ', None), ('X', 'key'), (' at ', None), ('Spin on This', 'bold'), ('.', None)]
print('ok: bold names')
