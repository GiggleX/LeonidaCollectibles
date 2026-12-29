"""Every field of leonidacollectibles.luau's table `parts` is one thing: a module, a function, a list or a value. usage: test_names.py [scripts folder]"""
import re, sys
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from source import whole
from collections import defaultdict
from pathlib import Path
FOLDER = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / 'scripts'
def kind(v):
    v = v.strip()
    if re.match(r'nil\b', v): return None
    if re.match(r'function\b', v): return 'function'
    if v.startswith('{') or v.startswith('table.clone'): return 'table'
    if re.match(r'require\b', v): return 'module'
    if re.match(r'-?[\d.]+\b(?!\s*\.\.)', v): return 'number'
    if re.match(r'(true|false)\b', v): return 'flag'
    if v.startswith('"'): return 'text'
    m = re.match(r'parts\.(\w+) [-+*/] ', v) or re.match(r'if .* then (-?\d+) ', v)
    return 'number' if m else None
def split(v):   # the values of a, b = ..., without the commas inside brackets
    out, deep, now = [], 0, ''
    for c in v:
        deep += (c in '({[') - (c in ')}]')
        if c == ',' and deep == 0: out.append(now); now = ''
        else: now += c
    return out + [now]
def fields(text):
    is_ = defaultdict(lambda: defaultdict(list)); text = re.sub(r'--(?!\[)[^\n]*', '', text)
    a = text.index('local parts: any = {'); b = text.index('\nlocal ', a + 10); own = text[a:b]
    for m in re.finditer(r'(\w+) = require\(', own): is_[m[1]]['module'].append(text[:a].count('\n') + 1)
    for i, l in enumerate(text.split('\n'), 1):
        m = re.match(r'\s*function parts\.(\w+)\(', l)
        if m: is_[m[1]]['function'].append(i)
        m = re.search(r'(?:^|\bthen |\bdo |\belse )\s*((?:[\w.\[\]]+, )*[\w.\[\]]+) (\+=|-=|=) (.*)', l)
        if m and 'parts.' in m[1] and not l.strip().startswith('local'):
            names, vals = m[1].split(', '), split(m[3])
            for n, v in zip(names, vals):
                n = re.fullmatch(r'parts\.(\w+)', n)
                k = 'number' if m[2] != '=' else kind(v)
                if n and k: is_[n[1]][k].append(i)
    return is_
def test_one_thing_each():
    f = fields(whole(FOLDER).replace('\t', '    ')); assert len(f) > 80, len(f)
    bad = {n: dict(k) for n, k in f.items() if len(k) > 1 or len(k.get('function', ())) > 1 or 'module' in k and len(k['module']) > 1}
    assert not bad, bad; print('     ', len(f), 'fields')
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f): f(); print('ok  ', n)
