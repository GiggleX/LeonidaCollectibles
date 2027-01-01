"""A small interpreter for the plain-Lua part of Luau that the mod is written in. Only for run_tests.py."""
import re
TOK = re.compile(r'''\s+|--[^\n]*|(?P<num>0x[0-9a-fA-F]+|\d+\.?\d*(?:e[+-]?\d+)?|\.\d+)|(?P<name>[A-Za-z_]\w*)|(?P<str>"(?:[^"\\\n]|\\.)*")|(?P<op>\.\.\.|\.\.=|[-+]=|\.\.|==|~=|<=|>=|[-+*/%^#<>=(){}\[\];:,.])''')
KW = set('and break do else elseif end false for function if in local nil not or repeat return then true until while'.split())
class LuaError(Exception): pass
class Steps: n = 0  # about what VISE counts for its limit of 120000 a tick: calls, returns and rounds of loops
class Break(Exception): pass
class Table:
    def __init__(s, items=(), **kw): s.d = {}; [s.d.__setitem__(i + 1, v) for i, v in enumerate(items)]; s.d.update(kw)
    def get(s, k): return s.d.get(norm(k))
    def set(s, k, v):
        k = norm(k)
        if k is None: raise LuaError('index is nil')
        if v is None: s.d.pop(k, None)
        else: s.d[k] = v
    def n(s):
        i = 0
        while i + 1 in s.d: i += 1
        return i
class Row(Table):  # one with a metatable: what it does not have itself is asked there
    def get(s, k):
        v = Table.get(s, k); ask = s.meta.get('__index')
        if v is not None or ask is None: return v
        if isinstance(ask, Table): return ask.get(k)
        r = ask(s, k); return (r[0] if r else None) if isinstance(r, list) else r
    def set(s, k, v):
        put = s.meta.get('__newindex')
        if Table.get(s, k) is not None or put is None: Table.set(s, k, v)
        else: put(s, k, v)
def setmetatable(t, meta): t.meta = meta; t.__class__ = Row; return t
def norm(k): return int(k) if isinstance(k, float) and k == int(k) else k
def truth(v): return v is not None and v is not False
def show(v):
    if v is None: return 'nil'
    if isinstance(v, bool): return str(v).lower()
    if isinstance(v, float) and v == int(v): return str(int(v))
    return v if isinstance(v, str) else '%.14g' % v if isinstance(v, (int, float)) else str(v)
def lex(src, name):
    out, i, line = [], 0, 1
    while i < len(src):
        if src.startswith('[[', i):   # a long text
            e = src.index(']]', i); out.append(('str', src[i + 2:e].removeprefix('\n'), line)); line += src.count('\n', i, e); i = e + 2; continue
        m = TOK.match(src, i)
        if not m: raise SyntaxError(f'{name}:{line}: {src[i:i+20]!r}')
        k = m.lastgroup
        if k:
            t = m[0]
            if k == 'name' and t in KW: k = 'op'
            if k == 'num': t = int(t, 16) if t[:2] == '0x' else float(t) if set(t) & set('.e') else int(t)
            if k == 'str': t = re.sub(r'\\(\d{1,3}|.)', lambda e: chr(int(e[1])) if e[1].isdigit() else {'n': '\n', 't': '\t', 'r': '\r'}.get(e[1], e[1]), t[1:-1])
            out.append((k, t, line))
        line += m[0].count('\n'); i = m.end()
    return out + [('eof', None, line)]
class Env:
    __slots__ = ('v', 'up')
    def __init__(s, up=None): s.v = {}; s.up = up
    def find(s, n):
        e = s
        while e is not None:
            if n in e.v: return e
            e = e.up
PRI = {'or': (1, 1), 'and': (2, 2), '<': (3, 3), '>': (3, 3), '<=': (3, 3), '>=': (3, 3), '~=': (3, 3), '==': (3, 3), '..': (5, 4), '+': (6, 6), '-': (6, 6), '*': (7, 7), '/': (7, 7), '%': (7, 7), '^': (10, 9)}
class Parser:
    def __init__(s, src, name): s.t = lex(src, name); s.i = 0; s.name = name
    def fail(s, why): raise SyntaxError(f'{s.name}:{s.t[s.i][2]}: {why}, at {s.t[s.i][1]!r}')
    def op(s, *o): k, t, _ = s.t[s.i]; return k == 'op' and t in o
    def take(s, *o):
        if s.op(*o): s.i += 1; return s.t[s.i - 1][1]
    def need(s, o): return s.take(o) or s.fail(f'expected {o}')
    def ident(s):
        if s.t[s.i][0] != 'name': s.fail('expected a name')
        s.i += 1; return s.t[s.i - 1][1]
    def block(s, *ends):
        out = []
        while not s.op(*ends) and s.t[s.i][0] != 'eof':
            line = s.t[s.i][2]; out.append((line, s.stat())); s.take(';')
            if out[-1][1][0] in ('return', 'break') and not s.op(*ends) and s.t[s.i][0] != 'eof': s.fail('code after return')
        return out
    def func(s, first=()):
        ps = list(first); s.need('(')
        while not s.take(')'): ps.append(s.ident()); s.take(',')
        b = s.block('end'); s.need('end'); return ('func', ps, b)
    def stat(s):
        if s.take('local'):
            if s.take('function'): n = s.ident(); return ('localfunc', n, s.func())
            ns = [s.ident()]
            while s.take(','): ns.append(s.ident())
            return ('local', ns, s.exprs() if s.take('=') else [])
        if s.take('if'):
            arms, other = [], None; c = s.expr(); s.need('then'); arms.append((c, s.block('elseif', 'else', 'end')))
            while s.take('elseif'): c = s.expr(); s.need('then'); arms.append((c, s.block('elseif', 'else', 'end')))
            if s.take('else'): other = s.block('end')
            s.need('end'); return ('if', arms, other)
        if s.take('for'):
            ns = [s.ident()]
            while s.take(','): ns.append(s.ident())
            kind = 'fornum' if s.take('=') else s.need('in') and 'forin'
            e = s.exprs(); s.need('do'); b = s.block('end'); s.need('end'); return (kind, ns, e, b)
        if s.take('while'): c = s.expr(); s.need('do'); b = s.block('end'); s.need('end'); return ('while', c, b)
        if s.take('do'): b = s.block('end'); s.need('end'); return ('do', b)
        if s.take('return'): return ('return', [] if s.op('end', 'else', 'elseif', 'until') or s.t[s.i][0] == 'eof' else s.exprs())
        if s.take('break'): return ('break',)
        if s.take('function'):
            line = s.t[s.i][2]; e = ('name', s.ident(), line)
            while s.take('.'): e = ('index', e, ('const', s.ident()), line)
            return ('assign', [e], [s.func()])
        e = s.suffixed()
        o = s.take('+=', '-=', '..=')
        if o: return ('assign', [e], [('bin', o[:-1], e, s.expr())])
        if s.op('=', ','):
            ts = [e]
            while s.take(','): ts.append(s.suffixed())
            s.need('=')
            if any(t[0] not in ('name', 'index') for t in ts): s.fail('cannot assign')
            return ('assign', ts, s.exprs())
        if e[0] not in ('call', 'method'): s.fail('not a statement')
        return ('expr', e)
    def exprs(s):
        out = [s.expr()]
        while s.take(','): out.append(s.expr())
        return out
    def expr(s, low=0):
        if s.op('not', '-', '#'): o = s.take('not', '-', '#'); l = ('un', o, s.expr(8))
        else: l = s.simple()
        while s.t[s.i][0] == 'op' and s.t[s.i][1] in PRI and PRI[s.t[s.i][1]][0] > low:
            o = s.t[s.i][1]; s.i += 1; l = ('bin', o, l, s.expr(PRI[o][1]))
        return l
    def simple(s):
        k, t, _ = s.t[s.i]
        if k in ('num', 'str'): s.i += 1; return ('const', t)
        if s.take('if'):
            c = s.expr(); s.need('then'); a = s.expr()
            if s.op('elseif'): s.t[s.i] = ('op', 'if', s.t[s.i][2]); return ('ifx', c, a, s.simple())
            s.need('else'); return ('ifx', c, a, s.expr())
        if s.op('nil', 'true', 'false'): return ('const', {'nil': None, 'true': True, 'false': False}[s.take('nil', 'true', 'false')])
        if s.take('function'): return s.func()
        if s.op('{'): return s.table()
        return s.suffixed()
    def table(s):
        s.need('{'); arr, kv = [], []
        while not s.take('}'):
            if s.t[s.i][0] == 'name' and s.t[s.i + 1][:2] == ('op', '='): n = s.ident(); s.i += 1; kv.append((('const', n), s.expr()))
            elif s.take('['): k = s.expr(); s.need(']'); s.need('='); kv.append((k, s.expr()))
            else: arr.append(s.expr())
            if not s.take(',', ';') and not s.op('}'): s.fail('expected , or }')
        return ('table', arr, kv)
    def suffixed(s):
        if s.take('('): e = ('paren', s.expr()); s.need(')')
        else: line = s.t[s.i][2]; e = ('name', s.ident(), line)
        while True:
            line = s.t[s.i][2]
            if s.take('.'): e = ('index', e, ('const', s.ident()), line)
            elif s.take('['): k = s.expr(); s.need(']'); e = ('index', e, k, line)
            elif s.take(':'): n = s.ident(); e = ('method', e, n, s.args(), line)
            elif s.op('('): e = ('call', e, s.args(), line)
            else: return e
    def args(s):
        s.need('('); a = [] if s.op(')') else s.exprs(); s.need(')'); return a
# These work on the bytes of a letter, which this small Lua doesn't have: tools-vise-runner/words tries the real ones in VISE's own Luau.
def pieces(s):
    out = []
    for w in s.split(): out += [' ', w]
    return Table(out)
# Names that stand out, as in leonidacollectibles_letters (tests/test_bold.py has the real ones)
STARS = re.compile(r'\*([^\s*][^*]*)\*')
def broken(line, word):
    marks = re.findall('[\1\2]', line); return [line + '\2', '\1' + word] if marks and marks[-1] == '\1' else [line, word]
def parts(line, each):
    how = None
    for x in re.split('([`\1\2])', line):
        if x == '`': how = None if how == 'key' else 'key'
        elif x in ('\1', '\2'): how = 'bold' if x == '\1' else None
        elif x: each(x, how)
BOLD = dict(bold=lambda s: STARS.sub('\1\\1\2', s), plainly=lambda s: STARS.sub(r'\1', s), broken=broken, parts=parts)
STAND_INS = {'leonidacollectibles_letters': Table(up=lambda s: s.upper(), low=lambda s: s.lower(), plain=lambda s: s.lower(), count=len, pieces=pieces, **BOLD), 'leonidacollectibles_words': Table(of=lambda s: s)}
class Lua:
    def __init__(s, globals_): globals_.setdefault('setmetatable', setmetatable); s.g = globals_; s.line = 0; s.name = '?'
    def run(s, src, name):
        if name in STAND_INS: return [STAND_INS[name]]
        s.name = name; return s.body(Parser(src, name).block(), Env())
    def body(s, b, env):
        for line, st in b:
            s.line = line; r = s.st(st, env)
            if r is not None: return r
    def many(s, es, env):
        out = []
        for i, e in enumerate(es):
            v = s.ev(e, env, True) if e[0] in ('call', 'method') else [s.ev(e, env)]
            out += v if i == len(es) - 1 else v[:1] or [None]
        return out
    def call(s, f, args, what='a value'):
        if not callable(f): raise LuaError(f'{s.name}:{s.line}: attempt to call {what} ({show(f)})')
        Steps.n += 1; r = f(*args); return r if isinstance(r, list) else [r]
    def fn(s, ps, b, env):
        def f(*a):
            e = Env(env)
            for i, p in enumerate(ps): e.v[p] = a[i] if i < len(a) else None
            r = s.body(b, e); Steps.n += 1; return [] if r is None else r
        return f
    def put(s, t, v, env):
        if t[0] == 'name':
            e = env.find(t[1])
            if e is None: raise LuaError(f'{s.name}:{s.line}: assignment to global {t[1]}')
            e.v[t[1]] = v
        else:
            o = s.ev(t[1], env)
            if not isinstance(o, Table): raise LuaError(f'{s.name}:{s.line}: assignment into {show(o)}')
            o.set(s.ev(t[2], env), v)
    def st(s, t, env):
        k = t[0]
        if k == 'expr': s.ev(t[1], env)
        elif k == 'local':
            v = s.many(t[2], env)
            for i, n in enumerate(t[1]): env.v[n] = v[i] if i < len(v) else None
        elif k == 'localfunc': env.v[t[1]] = None; env.v[t[1]] = s.ev(t[2], env)
        elif k == 'assign':
            v = s.many(t[2], env)
            for i, x in enumerate(t[1]): s.put(x, v[i] if i < len(v) else None, env)
        elif k == 'if':
            for c, b in t[1]:
                if truth(s.ev(c, env)): return s.body(b, Env(env))
            if t[2] is not None: return s.body(t[2], Env(env))
        elif k in ('fornum', 'forin', 'while'):
            if k == 'fornum':
                a = [s.ev(e, env) for e in t[2]]; step = a[2] if len(a) > 2 else 1
                def it(i=a[0]):
                    while i <= a[1] if step > 0 else i >= a[1]: yield [i]; i += step
                its, ns, b = it(), t[1], t[3]
            elif k == 'forin': its, ns, b = s.many(t[2], env)[0], t[1], t[3]
            else:
                def loop():
                    while truth(s.ev(t[1], env)): yield []
                its, ns, b = loop(), [], t[2]
            for v in its:
                Steps.n += 1; e = Env(env)
                for i, n in enumerate(ns): e.v[n] = v[i] if i < len(v) else None
                try: r = s.body(b, e)
                except Break: break
                if r is not None: return r
        elif k == 'do': return s.body(t[1], Env(env))
        elif k == 'return': return s.many(t[1], env)
        elif k == 'break': raise Break
    def ev(s, t, env, multi=False):
        if t[0] == 'ifx': return s.ev(t[2] if truth(s.ev(t[1], env)) else t[3], env)
        k = t[0]
        if k == 'const': return t[1]
        if k == 'name':
            e = env.find(t[1])
            if e is not None: return e.v[t[1]]
            if t[1] not in s.g: raise LuaError(f'{s.name}:{t[2]}: unknown global {t[1]}')
            return s.g[t[1]]
        if k == 'index':
            o = s.ev(t[1], env)
            if not isinstance(o, Table): raise LuaError(f'{s.name}:{t[3]}: attempt to index {show(o)}')
            return o.get(s.ev(t[2], env))
        if k in ('call', 'method'):
            if k == 'call': f = s.ev(t[1], env); a = s.many(t[2], env); line = t[3]
            else:
                o = s.ev(t[1], env); line = t[4]
                if not isinstance(o, Table): raise LuaError(f'{s.name}:{line}: method on {show(o)}')
                f = o.get(t[2]); a = [o] + s.many(t[3], env)
            s.line = line; r = s.call(f, a, str(t[1:3])[:60]); return r if multi else r[0] if r else None
        if k == 'func': return s.fn(t[1], t[2], env)
        if k == 'paren': return s.ev(t[1], env)
        if k == 'table':
            r = Table(s.many(t[1], env) if t[1] else [])
            r.d = {a: b for a, b in r.d.items() if b is not None}
            for a, b in t[2]: r.set(s.ev(a, env), s.ev(b, env))
            return r
        if k == 'un':
            v = s.ev(t[2], env)
            return (not truth(v)) if t[1] == 'not' else (-v or -0.0) if t[1] == '-' else v.n() if isinstance(v, Table) else len(v.encode())
        o, a = t[1], s.ev(t[2], env)
        if o == 'and': return s.ev(t[3], env) if truth(a) else a
        if o == 'or': return a if truth(a) else s.ev(t[3], env)
        b = s.ev(t[3], env)
        if o == '==': return type(a) is type(b) and a == b if isinstance(a, bool) or isinstance(b, bool) else a is b if isinstance(a, Table) else a == b
        if o == '~=': return not (a is b if isinstance(a, Table) or isinstance(b, Table) else a == b)
        ok = (str, int, float) if o == '..' else (int, float)
        both_text = o in '<><=>=' and isinstance(a, str) and isinstance(b, str)
        if not both_text and (isinstance(a, bool) or isinstance(b, bool) or not isinstance(a, ok) or not isinstance(b, ok)): raise LuaError(f'{s.name}:{s.line}: {show(a)} {o} {show(b)}')
        if o == '..': return show(a) + show(b)
        return {'+': lambda: a + b, '-': lambda: a - b, '*': lambda: a * b, '/': lambda: a / b, '%': lambda: a % b, '^': lambda: a ** b, '<': lambda: a < b, '>': lambda: a > b, '<=': lambda: a <= b, '>=': lambda: a >= b}[o]()
