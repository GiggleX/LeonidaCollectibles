"""The entries of all lists as columns: scripts/lib/leonidacollectibles_entries_1.luau to _8.luau. Run it last, after every tool that
changes a list, a code, a place or a note. The mod reads these files instead of building a table for each entry at its start (lib/leonidacollectibles_rows.luau).
usage: python -X utf8 tools/bake_entries.py [scripts folder] [--check]     --check: writes nothing, fails when the files are old"""
import re, struct, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / 'tests')); sys.setrecursionlimit(20000); sys.dont_write_bytecode = True
from minilua import Lua, Table  # the small interpreter of the tests


def vals(t): return [t.get(i) for i in range(1, t.n() + 1)]
def match(s, pattern):  # only what the modules below ask for
    m = re.search(pattern.replace('%a', '[A-Za-z]').replace('%d', '[0-9]').replace('%-', '-'), s)
    return None if m is None else list(m.groups()) or m[0]
def run(name, lib):
    G = dict(ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)), pairs=lambda t: iter([[k, v] for k, v in list(t.d.items())]), string=Table(match=match), math=Table(),
             table=Table(insert=lambda t, v: t.set(t.n() + 1, v)), vise=Table(), require=lambda n: run(n, lib))
    text = re.sub(r'(?m)\} :: \{ \[string\]: .+ \}( \})$', r'}\1', (lib / (name + '.luau')).read_text(encoding='utf-8')).replace(' :: any', '').replace(' :: { any }', '')  # without its types
    r = Lua(G).run(text, name)
    return first(r)

HEAD = '-- Made by tools/bake_entries.py from the lists. Not to be changed by hand.\n'
LISTS = ['data', 'extra', 'activities', 'more', 'animals', 'lists', 'finds', 'finds2', 'finds3', 'services']   # a list that is in two of them: the later entries are added to the first ones
GROUPED = 'cheat event armor package salon food store fuel money leisure scenery decor'.split()   # under headings: leonidacollectibles_folds
BY = dict(waink='group', race='set', challenge='set', gym='item', garage='places', hunting='hunting', egg='eggs', dive='codes', wyman='codes', **dict.fromkeys(GROUPED, 'set'))
PLACES = 'places', 'hunting', 'eggs'   # tables of leonidacollectibles_world: the game's own places
BIT = dict(nowhere=1, both=2, rough=16)
POOLS = ['note', 'names', 'stat', 'areas', 'marks', 'group']


def located():   # id -> what tools/located.tsv says
    out = {}
    for l in (HERE / 'located.tsv').read_text(encoding='utf-8').splitlines():
        if l and l[0] != '#' and not l.startswith('id\t'): r = l.split('\t'); assert len(r) == 7 and r[0] not in out, l; out[r[0]] = r
    return out


def first(r): return (r[0] if r else None) if isinstance(r, list) else r


def joaat(s):
    h = 0
    for b in s.lower().encode():
        h = (h + b) & 0xffffffff; h = (h + (h << 10)) & 0xffffffff; h ^= h >> 6
    h = (h + (h << 3)) & 0xffffffff; h ^= h >> 11
    return (h + (h << 15)) & 0xffffffff


def lit(v):
    if isinstance(v, bool): return 'true' if v else 'false'
    if isinstance(v, bytes):
        v = v.decode('latin-1')
        return '"' + re.sub(r'[^ -~]|["\\]', lambda m: ('\\%03d' if v[m.end():m.end() + 1] in tuple('0123456789') else '\\%d') % ord(m[0]), v) + '"'
    if isinstance(v, str): return lit(v.encode('utf-8'))
    if isinstance(v, Table): n = v.n(); return lit(vals(v) if n == len(v.d) else {**{i: v.get(i) for i in range(1, n + 1)}, **v.d})
    if isinstance(v, (list, tuple)): return '{' + ','.join(map(lit, v)) + '}'
    if isinstance(v, dict):
        n = 0
        while n + 1 in v: n += 1
        return '{' + ','.join([lit(v[i]) for i in range(1, n + 1)] + ['[%s]=%s' % (lit(k), lit(v[k])) for k in sorted((k for k in v if not (isinstance(k, int) and 1 <= k <= n)), key=str)]) + '}'
    if isinstance(v, float) and v == int(v): v = int(v)
    return repr(v)


def bake(lib):
    load = lambda name: run('leonidacollectibles_' + name, lib)
    def merged(name):
        out = {}
        for part in vals(load(name)): out.update(part.d)
        return out
    added, linked, world = load('added'), load('linked'), load('world')
    folds, codes, marks = load('folds'), merged('codes'), merged('marks')
    places = merged('places'); places.update(added.get('places').d)
    more_keys, drop = added.get('keys').d, added.get('drop').d
    look = lambda t, k: linked.get(t).get(k)
    def all_keys(sid, own): return own if sid not in more_keys else Table(vals(own or Table()) + vals(more_keys[sid]))

    rough = set(places)   # their height is only that of the closest place we know
    cats, ids, names, xyz, keys, bits, few = [], [], [], [], [], [], {}
    nth, number = [], {}   # which of the names each entry has, 0: none of its own
    at = {f: [] for f in POOLS}; values = {f: [] for f in POOLS}; seen = {f: {} for f in POOLS}
    def put(field, value):  # its place among the values; the same text or number once, a table only when it is the very same
        if value is None: at[field].append(0); return
        mark = id(value) if isinstance(value, Table) else value
        if mark not in seen[field]: values[field].append(value); seen[field][mark] = len(values[field])
        at[field].append(seen[field][mark])
    lists, hints = {}, load('hints').d   # hints: notes for entries that have none
    late, areas_of, put_late = located(), {}, set()
    for c in (c for name in LISTS for c in vals(load(name))):
        if c.get('id') in lists: lists[c.get('id')][1].extend(vals(c.get('spots')))
        else: lists[c.get('id')] = c, vals(c.get('spots'))
    for c, rows in lists.values():
        for s in rows: areas_of[s.get(1)] = s.get('areas')
    for cid, (c, rows) in lists.items():
        extra = added.get('spots').get(cid)
        if extra is not None:
            rows = [s for s in rows if not drop.get(s.get(1))] + vals(extra)
            rough |= {s.get(1) for s in vals(extra)}
            for s in rows: s.set('keys', all_keys(s.get(1), s.get('keys')))
        cat = dict(id=cid, name=c.get('name'), one=c.get('one'), hint=c.get('hint'), found=0, live=c.get('live'), done=c.get('done'), more=c.get('more') is True, quiet=c.get('quiet'), areas=c.get('areas') is True,
                   kind=c.get('kind'), base=c.get('base'), keyed=False, burns=False, marked=None, total=len(rows), n=len(rows))
        by = BY.get(cid)
        if by not in (None, 'group', 'set'):
            cat['items'] = world.get('trust').get(cid); cat['sure'] = cat['items'] and cid != 'wyman'
        for s in rows:
            sid, n, a = s.get(1), len(ids), s.get('areas'); s = {k: v for k, v in s.d.items()}
            if sid in places and isinstance(s.get(2), str): s[5], (s[2], s[3], s[4]) = s[2], vals(places[sid])
            if sid in late:
                _, x, y, z, radius, like, text = late[sid]; put_late.add(sid); s['note'] = text
                if x or like:
                    assert isinstance(s.get(2), str) and a is None, sid + ' has a location'
                    if like: a = s['areas'] = areas_of[like]; assert a is not None, like
                    elif radius: a = s['areas'] = Table([round(float(v)) for v in (x, y, z, radius)])
                    else: s[5], s[2], s[3], s[4] = s[2], float(x), float(y), float(z)
            short = isinstance(s.get(2), str)  # no place of its own
            x, y, z = vals(a)[:3] if a is not None else (0, 0, 0) if short else (s.get(2), s.get(3), s.get(4))
            ids.append(sid); xyz.append(struct.pack('<fff', x, y, z)); name = look('names', sid) or (s.get(2) if short else s.get(5)) or ''
            if name and name not in number: names.append(name); number[name] = len(names)
            nth.append(number.get(name, 0))
            bits.append((BIT['nowhere'] if short and a is None else 0) + (BIT['both'] if s.get('both') else 0) + (BIT['rough'] if sid in rough else 0))
            key = s.get('key') or look('codes', sid) or codes.get(sid); keys.append(key or 0)
            assert key is None or 0 < key < 2 ** 32, sid
            put('areas', None if a is None else Raw(struct.pack('<%dh' % a.n(), *(int(v) for v in vals(a)))))
            k = s.get('keys'); put('names', None if k is None or not k.n() else k if k.n() > 1 else k.get(1))
            put('group', first(folds.get('group')(s.get(5))) if by == 'group' else s.get('set') if by == 'set' else None)
            own_marks = marks.get(sid) or s.get('marks')
            put('stat', s.get('stat')); put('marks', own_marks); put('note', late[sid][6] if sid in late else look('loose', sid) or s.get('note') or look('notes', sid) or hints.pop(sid, None))
            item = world.get('items').get(sid) if by == 'item' else None
            for field, v in dict(code=s.get('code'), burnt=s.get('burnt'), place=world.get(by).get(sid) if by in PLACES else None, item=item and joaat('document_membership_gym_' + item)).items():
                if v is not None: few.setdefault(field, []).extend((n, v))
            cat['total'] -= 1 if first(linked.get('extra')(sid)) else 0
            cat['keyed'] = cat['keyed'] or key is not None; cat['burns'] = cat['burns'] or s.get('burnt') is not None; cat['marked'] = bool(cat['marked']) or own_marks is not None
        cats.append({k: v for k, v in cat.items() if v is not None})
    assert put_late == set(late), set(late) - put_late
    if hints: print('hints for entries that have a note or are not there:', len(hints), *list(hints)[:8])
    assert len(ids) < 16384 and not any('\n' in t for t in ids + names + values['note'])
    half = len(xyz) // 2; u16 = lambda l: struct.pack('<%dH' % len(l), *l)
    return ['return { places = %s }' % lit(b''.join(xyz[:half])), 'return { places = %s }' % lit(b''.join(xyz[half:])),
            'return { ids = %s, cats = %s }' % (lit('\n'.join(ids)), lit(cats)),
            'return { keys = %s, bits = %s }' % (lit(struct.pack('<%dI' % len(keys), *keys)), lit(bytes(bits))),
            'return { at = %s }' % lit({f: u16(l) for f, l in at.items()}),
            'return ' + lit({f: '\n'.join(v) if f == 'note' else v for f, v in values.items() if f != 'areas'}),
            'return { few = %s, areas = %s }' % (lit(few), lit([v.b for v in values['areas']])),
            'return { names = %s, nth = %s }' % (lit('\n'.join(names)), lit(u16(nth)))], len(ids), len(cats)


class Raw(Table):  # the places of an animal: like a table, each one for itself
    def __init__(s, b): s.b = b


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if a != '--check']; lib = Path(args[0] if args else HERE.parent / 'scripts') / 'lib'
    texts, n, lists = bake(lib); old = []
    for i, text in enumerate(texts, 1):
        file = lib / f'leonidacollectibles_entries_{i}.luau'; assert len(HEAD + text) < 220 * 1024, f'{file.name} is too long for VISE'
        if not file.exists() or file.read_text(encoding='utf-8') != HEAD + text + '\n':
            old.append(file.name)
            if '--check' not in sys.argv: file.write_text(HEAD + text + '\n', encoding='utf-8', newline='\n')
    print(f'{n} entries in {lists} lists;', ', '.join(old) or 'nothing', 'changed')
    sys.exit(1 if old and '--check' in sys.argv else 0)
