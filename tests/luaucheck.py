"""Reads Luau files as the compiler would (syntax, names) without running them.
usage: python -I tests/luaucheck.py <file.luau>...   Prints the global names used and the most locals in one function (Luau allows 200, and does not count constants)."""
import re, sys
from pathlib import Path
TOK = re.compile(r'''\s+|--\[(=*)\[.*?\]\1\]|--[^\n]*|(?P<num>0[xX][0-9a-fA-F_]+|0b[01_]+|\d[\d_]*\.?\d*(?:e[+-]?\d+)?|\.\d+)|(?P<name>[A-Za-z_]\w*)|(?P<str>\[(?P<eq>=*)\[.*?\](?P=eq)\]|"(?:[^"\\\n]|\\.|\\\n)*"|'(?:[^'\\\n]|\\.)*'|`(?:[^`\\]|\\.)*`|\[\[.*?\]\])|(?P<op>\.\.\.|\.\.=|\.\.|//=|//|->|::|[-+*/%^]=|==|~=|<=|>=|[-+*/%^#<>=(){}\[\];:,.?|&@])''', re.S)
KW = set('and break do else elseif end false for function if in local nil not or repeat return then true until while'.split())
PRI = {'or': (1, 1), 'and': (2, 2), **{o: (3, 3) for o in ('<', '>', '<=', '>=', '~=', '==')}, '..': (5, 4), '+': (6, 6), '-': (6, 6), '*': (7, 7), '/': (7, 7), '//': (7, 7), '%': (7, 7), '^': (10, 9)}
class P:
    def __init__(s, path):
        src = path.read_text(encoding='utf-8'); s.name = path.name; s.t = []; i = 0; line = 1
        while i < len(src):
            m = TOK.match(src, i)
            if not m: raise SyntaxError(f'{s.name}:{line}: {src[i:i+20]!r}')
            k = m.lastgroup if m.lastgroup in ('num', 'name', 'str', 'op') else None
            if k: s.t.append(('op' if k == 'name' and m[0] in KW else k, m[0], line))
            line += m[0].count('\n'); i = m.end()
        s.t.append(('eof', '<end>', line)); s.i = 0; s.scopes = [{}]; s.fn = [0]; s.globals = {}; s.most = 0; s.top = []; s.inner = 0; s.main = False  # main: inside `start`, which holds all of leonidacollectibles.luau
    def fail(s, w): raise SyntaxError(f'{s.name}:{s.t[s.i][2]}: {w}, at {s.t[s.i][1]!r}')
    def op(s, *o): return s.t[s.i][0] == 'op' and s.t[s.i][1] in o
    def word(s, w): return s.t[s.i][:2] == ('name', w)
    def take(s, *o):
        if s.op(*o): s.i += 1; return s.t[s.i - 1][1]
    def need(s, o): return s.take(o) or s.fail('expected ' + o)
    def ident(s):
        if s.t[s.i][0] != 'name': s.fail('expected a name')
        s.i += 1; return s.t[s.i - 1][1]
    def declare(s, n): s.scopes[-1][n] = 1; s.fn[-1] += 1; s.most = max(s.most, s.fn[-1]); s.inner = max(s.inner, s.fn[-1] if len(s.fn) > (2 if s.main else 1) else 0)
    def outer(s): return len(s.fn) == len(s.scopes) == (2 if s.main else 1)
    def use(s, n):
        if not any(n in x for x in s.scopes): s.globals.setdefault(n, s.t[s.i - 1][2])
    # types: only skipped
    def type(s):
        s.take('|', '&'); s.type1()
        while s.take('|', '&'): s.type1()
    def type1(s):
        if s.take('('):
            while not s.take(')'):
                if s.t[s.i][0] == 'name' and s.t[s.i + 1][1] == ':': s.i += 2
                s.take('...'); s.type(); s.take(',')
            if s.take('->'): s.ret()
        elif s.take('{'):
            while not s.take('}'):
                if s.take('['): s.type(); s.need(']'); s.need(':')
                elif s.t[s.i][0] == 'name' and s.t[s.i + 1][1] == ':': s.i += 2
                s.type(); s.take(',', ';')
        elif s.t[s.i][0] == 'str' or s.op('nil', 'true', 'false'): s.i += 1
        else:
            s.ident()
            if s.t[s.i - 1][1] == 'typeof' and s.take('('): s.expr(); s.need(')')
            while s.take('.'): s.ident()
            if s.take('<'):
                while not s.take('>'): s.type(); s.take(',')
        while s.take('?'): pass
    def ret(s): s.take('...'); s.type()
    def body(s, *ends, names=()):
        s.scopes.append({}); had = s.fn[-1]
        for n in names: s.declare(n)
        s.block(*ends); s.scopes.pop(); s.fn[-1] = had
    def block(s, *ends):
        while not s.op(*ends) and s.t[s.i][0] != 'eof':
            last = s.op('return', 'break') or s.word('continue') and s.t[s.i + 1][1] in ('end', 'else', 'elseif', 'until', ';')
            s.stat(); s.take(';')
            if last and not s.op(*ends) and s.t[s.i][0] != 'eof': s.fail('code after return')
    def func(s, first=()):
        s.need('('); ps = list(first)
        while not s.take(')'):
            if s.take('...'): 
                if s.take(':'): s.type()
            else:
                ps.append(s.ident())
                if s.take(':'): s.type()
            s.take(',') or s.op(')') or s.fail('expected , or )')
        if s.take(':'): s.ret()
        s.fn.append(0); s.body('end', names=ps); s.fn.pop(); s.need('end')
    def names(s):
        out = []
        while True:
            out.append(s.ident())
            if s.take(':'): s.type()
            if not s.take(','): return out
    def stat(s):
        if s.take('local'):
            if s.take('function'):
                n = s.ident(); s.declare(n)
                if s.outer(): s.top.append(([n], None))
                if n == 'start' and len(s.fn) == 1: s.main, s.top = True, []; s.func(); s.main = False; return
                return s.func()
            ns = s.names(); a = s.i
            if s.take('='): s.exprs()
            if s.outer(): s.top.append((ns, s.t[a + 1:s.i]))
            for n in ns: s.declare(n)
        elif s.take('if'):
            s.expr(); s.need('then'); s.body('elseif', 'else', 'end')
            while s.take('elseif'): s.expr(); s.need('then'); s.body('elseif', 'else', 'end')
            if s.take('else'): s.body('end')
            s.need('end')
        elif s.take('for'):
            ns = s.names(); s.take('=', 'in') or s.fail('expected = or in'); s.exprs(); s.need('do'); s.body('end', names=ns); s.need('end')
        elif s.take('while'): s.expr(); s.need('do'); s.body('end'); s.need('end')
        elif s.take('repeat'): s.scopes.append({}); had = s.fn[-1]; s.block('until'); s.need('until'); s.expr(); s.scopes.pop(); s.fn[-1] = had
        elif s.take('do'): s.body('end'); s.need('end')
        elif s.take('return'):
            if not s.op('end', 'else', 'elseif', 'until', ';') and s.t[s.i][0] != 'eof': s.exprs()
        elif s.take('break'): pass
        elif s.word('continue') and s.t[s.i + 1][1] in ('end', 'else', 'elseif', 'until', ';'): s.i += 1
        elif s.take('function'):
            s.use(s.ident()); me = ()
            while s.take('.'): s.ident()
            if s.take(':'): s.ident(); me = ('self',)
            s.func(me)
        elif (s.word('type') or s.word('export')) and s.t[s.i + 1][0] == 'name':
            if s.word('export'): s.i += 1
            s.i += 1; s.ident()
            if s.take('<'):
                while not s.take('>'): s.i += 1
            s.need('='); s.type()
        else:
            k = s.suffixed()
            if s.op('=', ','):
                if k == 'call': s.fail('cannot assign')
                while s.take(','): s.suffixed()
                s.need('='); s.exprs()
            elif s.take('+=', '-=', '*=', '/=', '//=', '%=', '^=', '..='): s.expr()
            elif k != 'call': s.fail('not a statement')
    def exprs(s):
        s.expr()
        while s.take(','): s.expr()
    def expr(s, low=0):
        if s.take('not', '-', '#'): s.expr(8)
        else: s.simple()
        while s.take('::'): s.type()
        while s.t[s.i][0] == 'op' and s.t[s.i][1] in PRI and PRI[s.t[s.i][1]][0] > low: o = s.t[s.i][1]; s.i += 1; s.expr(PRI[o][1])
    def simple(s):
        if s.t[s.i][0] in ('num', 'str'): s.i += 1
        elif s.take('nil', 'true', 'false', '...'): pass
        elif s.take('function'): s.func()
        elif s.take('if'):
            s.expr(); s.need('then'); s.expr()
            while s.take('elseif'): s.expr(); s.need('then'); s.expr()
            s.need('else'); s.expr()
        elif s.op('{'): s.table()
        else: s.suffixed()
    def table(s):
        s.need('{')
        while not s.take('}'):
            if s.t[s.i][0] == 'name' and s.t[s.i + 1][:2] == ('op', '='): s.i += 2; s.expr()
            elif s.take('['): s.expr(); s.need(']'); s.need('='); s.expr()
            else: s.expr()
            s.take(',', ';') or s.op('}') or s.fail('expected , or }')
    def suffixed(s):
        k = 'name'
        if s.take('('): s.expr(); s.need(')'); k = 'paren'
        else: s.use(s.ident())
        while True:
            if s.take('.'): s.ident(); k = 'index'
            elif s.take('['): s.expr(); s.need(']'); k = 'index'
            elif s.op(':') : s.i += 1; s.ident(); s.args(); k = 'call'
            elif s.op('(', '{') or s.t[s.i][0] == 'str': s.args(); k = 'call'
            else: return k
    def args(s):
        if s.op('{'): return s.table()
        if s.t[s.i][0] == 'str': s.i += 1; return
        s.need('(')
        if not s.take(')'): s.exprs(); s.need(')')
ROOM = 190  # Luau stops at 200 registers; some are needed for the values of a statement
def held(p):
    """The locals at the top of the file that take a register. As Luau does it, a local with a fixed value that is never written takes none."""
    t = p.t; written = set(); inside = []
    for i, x in enumerate(t):
        if x[0] == 'op' and x[1] in ('{', '(', '['): inside.append(x[1])
        elif x[0] == 'op' and x[1] in ('}', ')', ']'): inside.pop()
        elif x[0] == 'name' and not inside and t[i - 1][1] not in ('.', ':', 'local', 'for'):   # not a field of a table
            j, names = i, []
            while t[j][0] == 'name' and t[j + 1][1] == ',': names.append(t[j][1]); j += 2
            if t[j][0] == 'name' and t[j + 1][1] in ('=', '+=', '-=', '*=', '/=', '//=', '%=', '^=', '..='):
                b = i
                while t[b - 1][1] == ',' and t[b - 2][0] == 'name': b -= 2
                if t[b - 1][1] not in ('local', 'for'): written.update(names + [t[j][1]])
    n, fixed = 0, set()
    for names, value in p.top:
        ok = value is not None and all(x[0] in ('num', 'str') or x[1] in ('true', 'false', '+', '-', '*', '/', ',', '(', ')') or x[0] == 'name' and x[1] in fixed for x in value)
        if ok and value and not any(x in written for x in names): fixed.update(names)
        else: n += len(names)
    return n
KNOWN = set('assert buffer error getmetatable setmetatable ipairs pairs next math pcall rawget rawset rawequal require select string table tonumber tostring type typeof utf8 vise bit32 coroutine task print xpcall unpack vector gcinfo os'.split())
def check(path):
    p = P(path); p.block()
    if p.t[p.i][0] != 'eof': p.fail('unexpected')
    n = max(held(p), p.inner)
    if n > ROOM: raise SyntaxError(f'{path}: {n} locals at the top take a register, and {ROOM} is the most allowed here (Luau: 200)')
    return {n: l for n, l in p.globals.items() if n not in KNOWN}, n
if __name__ == '__main__':
    bad = 0
    for f in map(Path, sys.argv[1:]):
        try: g, m = check(f); print(f'{f.name}: ok, {m} registers at the top', ('UNKNOWN NAMES ' + str(g)) if g else ''); bad += bool(g)
        except SyntaxError as e: print('SYNTAX', e); bad += 1
    sys.exit(bad > 0)
