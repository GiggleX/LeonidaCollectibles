"""For build_mod.py, after stages.py: moves the menu out of leonidacollectibles.luau into lib/leonidacollectibles_menu.luau, so that both stay small.
It reads the names as the compiler does (tests/luaucheck.py). What both files use goes through one table, `share`:
a name that is only set once is copied into a local of the other file, and one that changes is a field of `share` in both."""
import re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'tests'))
import luaucheck as lc
SETS = ('=', '+=', '-=', '*=', '/=', '//=', '%=', '^=', '..=')

class Name(str):
    at = -1

class Reader(lc.P):
    """Every local at the top (of the file or of `start`): where it is declared, used and changed. Places are token numbers."""
    def __init__(s, text):
        s.name = 'leonidacollectibles.luau'; s.t = []; s.pos = []; i = 0; line = 1
        while i < len(text):
            m = lc.TOK.match(text, i); assert m, text[i:i + 40]
            k = m.lastgroup if m.lastgroup in ('num', 'name', 'str', 'op') else None
            if k: s.t.append(('op' if k == 'name' and m[0] in lc.KW else k, m[0], line)); s.pos.append((i, m.end()))
            line += m[0].count('\n'); i = m.end()
        s.t.append(('eof', '<end>', line)); s.pos.append((i, i)); s.i = 0; s.scopes = [{}]; s.fn = [0]; s.globals = {}; s.most = 0; s.top = []; s.inner = 0; s.main = False
        s.locals = []; s.said = []   # said: the statements that declare: (first token, last token, names, has values)
        s.block()
    def ident(s): n = Name(super().ident()); n.at = s.i - 1; return n
    def declare(s, n):
        super().declare(n); d = None
        if s.outer(): d = {'name': str(n), 'at': n.at, 'uses': [], 'sets': []}; s.locals.append(d)
        s.scopes[-1][n] = d or 1
    def use(s, n):
        for x in reversed(s.scopes):
            if n in x:
                if x[n] != 1: x[n]['uses'].append(n.at); x[n]['sets'] += [n.at] if s.t[n.at - 1][1] == 'function' and s.t[n.at - 1][0] == 'op' and s.t[n.at + 1][1] == '(' else []
                return
        super().use(n)
    def names(s):
        out = super().names(); s.last = out; return out
    def stat(s):
        a, top = s.i, s.outer(); super().stat(); b = s.i
        if s.t[a][1] == 'local' and s.t[a + 1][1] != 'function':
            if top:
                deep = 0; eq = None; ns = []
                for j in range(a + 1, b):   # the names stand at the front, each with its type
                    w = s.t[j]
                    if w[0] == 'op' and w[1] in '({[': deep += 1
                    elif w[0] == 'op' and w[1] in ')}]': deep -= 1
                    elif deep == 0 and w[:2] == ('op', '='): eq = j; break
                    elif deep == 0 and w[0] == 'name' and s.t[j - 1][1] in ('local', ','): ns.append(j)
                s.said.append((a, b, ns, eq))
        elif s.t[a][0] == 'name' or s.t[a][:2] == ('op', '('):
            deep = 0; first = a; goals = []
            for j in range(a, b):
                w = s.t[j]
                if w[0] == 'op' and w[1] in ('(', '{', '['): deep += 1
                elif w[0] == 'op' and w[1] in (')', '}', ']'): deep -= 1
                elif deep == 0 and w[0] == 'op' and (w[1] == ',' or w[1] in SETS):
                    if j == first + 1: goals.append(first)
                    first = j + 1
                    if w[1] != ',':
                        for x in s.scopes:
                            for d in x.values():
                                if d != 1: d['sets'] += [g for g in goals if g in d['uses']]
                        break

def split(text, begin, end, module, what):
    assert text.count(begin) == text.count(end) == 1; lo, hi = text.index(begin), text.index(end)
    r = Reader(text); assert not any(k == 'str' and w[0] == '`' for k, w, _ in r.t), 'names inside a `text` are not read here'
    inside = lambda i: lo <= r.pos[i][0] < hi
    taken, given, live = [], [], {}   # the menu takes these, gives these, and these change
    for d in r.locals:
        crosses = any(inside(u) != inside(d['at']) for u in d['uses'])
        if not crosses: continue
        if d['sets']: live[d['at']] = d
        elif inside(d['at']): given.append(d['name'])
        else: assert r.pos[d['at']][0] < lo or not any(inside(u) for u in d['uses']), d['name']; taken.append(d['name'])
    both = taken + given + [d['name'] for d in live.values()]; assert len(set(both)) == len(both), 'two names alike go through share'
    new = []   # (from, to, text)
    for a, b, ns, eq in r.said:
        mine = [n for n in ns if n in live]
        if not mine: continue
        A, B = r.pos[a][0], r.pos[b - 1][1]; nm = lambda n: r.t[n][1]
        if eq is None:
            rest = [n for n in ns if n not in live]
            assert not rest, [nm(n) for n in ns]   # none so far
            new.append((A, B, ''.join(f'share.{nm(n)} = nil' + ('; ' if n != ns[-1] else '') for n in ns)))
        elif len(mine) == len(ns): new.append((A, r.pos[eq][0], ', '.join('share.' + nm(n) for n in ns) + ' '))
        else: new.append((B, B, '\n' + '; '.join(f'share.{nm(n)} = {nm(n)}' for n in mine)))
    for d in live.values():
        assert any(d['at'] in ns for _, _, ns, _ in r.said), d['name'] + ' is a function that is written anew'
        for u in d['uses']: new.append((*r.pos[u], 'share.' + d['name']))
    new.sort(); out = []; at = 0; cut = {}
    for a, b, t in new:
        assert a >= at, text[a - 40:b + 40]
        for m in (lo, hi):
            if at <= m <= a and m not in cut: out.append(text[at:m]); at = m; cut[m] = len(out)
        out.append(text[at:a]); out.append(t); at = b
    for m in (lo, hi):
        if m not in cut: out.append(text[at:m]); at = m; cut[m] = len(out)
    out.append(text[at:])
    before, body, after = ''.join(out[:cut[lo]]), ''.join(out[cut[lo]:cut[hi]]), ''.join(out[cut[hi]:])
    lines = lambda names, how: ''.join(how(names[i:i + 8]) + '\n' for i in range(0, len(names), 8))
    copy = lambda n: 'local ' + ', '.join(n) + ' = ' + ', '.join('share.' + x for x in n)
    give = lambda n: ', '.join('share.' + x for x in n) + ' = ' + ', '.join(n)
    k = '\nlocal function start()\n'; assert before.count(k) == 1
    before = before.replace(k, k + 'local share: any = {} -- what this file and its parts both use (tools/split.py)\n')
    main = (before + lines(taken, give) + f'vise.wait(0)\ndo -- {what}: it only runs once, and then its code goes\n\tlocal box: any = require("{module}")\n\tlocal run = box[1]\n\tbox[1] = nil\n\trun(share)\nend\n' + lines(given, copy) + after)
    part = (f'--!nonstrict\n-- {what}: a part of leonidacollectibles.luau, which runs it once at its start. Made by tools/split.py.\nlocal once = {{}}\nonce[1] = function(share: any)\n'
        + lines(taken, copy) + body.rstrip('\n') + '\n' + lines(given, give) + 'end\nreturn once\n')
    print(f'{module}: {len(part) // 1024} KB, leonidacollectibles.luau: {len(main) // 1024} KB; {len(taken)} names taken, {len(given)} given, {len(live)} shared')
    return main, part

def menu(text):
    find = lambda t: re.search(r'(?m)^-- ' + t + r' -{12,}$', text)[0]
    return split(text, '\n' + find('The menu') + '\n', '\n' + find('The progress box') + '\n', 'leonidacollectibles_menu', 'The menu')
