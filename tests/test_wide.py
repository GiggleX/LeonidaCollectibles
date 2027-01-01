"""The wide menu without the game: its keys, what it shows and that nothing leaves the panel.
usage: python -X utf8 -I tests/test_wide.py [folder for pages to look at] [folder of the pictures]"""
import html, json, math, re, struct, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'tools')); import texts as TEXTS
from minilua import Lua, Table as T, show, STAND_INS
LIB = HERE.parent / 'scripts/lib'
one_test = sys.argv[2] if sys.argv[1:2] == ['--test'] else None; OUT = Path(sys.argv[1]) if len(sys.argv) > 1 and not one_test else None; PICS = sys.argv[2] if len(sys.argv) > 2 else ''
def D(d): t = T(); t.d.update(d); return t
vals = lambda t: [t.get(i) for i in range(1, t.n() + 1)]
one = lambda r: r[0] if isinstance(r, list) and r else None if r == [] else r
class Font:   # the widths of the letters in Windows' own font, as VISE's layer has them
    def __init__(s, path):
        try: b = Path(path).read_bytes()
        except OSError: s.w = None; return
        tab = {b[12 + i * 16:16 + i * 16]: struct.unpack('>I', b[20 + i * 16:24 + i * 16])[0] for i in range(struct.unpack('>H', b[4:6])[0])}
        u = lambda f, at: struct.unpack('>' + f, b[at:at + struct.calcsize(f)])
        s.em = u('H', tab[b'head'] + 18)[0]; n = u('H', tab[b'hhea'] + 34)[0]; c = tab[b'cmap']; s.w = {}
        for i in range(u('H', c + 2)[0]):
            pid, eid, off = u('HHI', c + 4 + i * 8); f = c + off
            if (pid, eid) == (3, 1) and u('H', f)[0] == 4:
                k = u('H', f + 6)[0] // 2; end, start, delta, rng = f + 14, f + 16 + 2 * k, f + 16 + 4 * k, f + 16 + 6 * k
                for j in range(k):
                    e, a, d, r = (u('H', p + 2 * j)[0] for p in (end, start, delta, rng))
                    for ch in range(a, min(e, 0x24FF) + 1):
                        g = (ch + d) & 0xFFFF if r == 0 else (lambda v: (v + d) & 0xFFFF if v else 0)(u('H', rng + 2 * j + r + 2 * (ch - a))[0])
                        s.w[ch] = u('H', tab[b'hmtx'] + 4 * min(g, n - 1))[0] / s.em
    def of(s, text, size): return sum(s.w.get(ord(c), 0.55) if s.w else guess_width(c) for c in text) * size / 1.33   # a size is the height of the line
def guess_width(c):   # without that font, such as on GitHub's Linux: about as wide as it is there
    return 0.25 if c in " .,:;'!|()[]ilIj" else 0.36 if c in '-frt/"' else 0.88 if c in 'mMW@%' else 0.66 if c.isupper() else 0.55
FONTS = [Font('C:/Windows/Fonts/' + f) for f in ('segoeui.ttf', 'seguisb.ttf', 'segoeuib.ttf')]
def pat(p):
    out, i = '', 0
    while i < len(p):
        if p[i] == '%': i += 1; out += {'s': r'\s', 'S': r'\S', 'd': r'\d', 'D': r'\D', 'w': 'A-Za-z0-9' if out.rfind('[') > out.rfind(']') else '[A-Za-z0-9]', 'a': 'A-Za-z' if out.rfind('[') > out.rfind(']') else '[A-Za-z]', 'p': r'!-/:-@\[-`{-~', 'l': 'a-z' if out.rfind('[') > out.rfind(']') else '[a-z]', 'c': r'\x00-\x1f\x7f' if out.rfind('[') > out.rfind(']') else r'[\x00-\x1f\x7f]', 'x': '[0-9A-Fa-f]'}.get(p[i], re.escape(p[i]))
        else: out += '\\|' if p[i] == '|' else p[i]
        i += 1
    return re.compile(out)
def base():
    b = lambda s: s.encode('utf-8', 'surrogateescape'); t = lambda s: s.decode('utf-8', 'surrogateescape')
    def sub(s, i, j=-1): r = b(s); n = len(r); i = int(i); j = int(j); i = max(1, i if i >= 0 else n + i + 1); j = j if j >= 0 else n + j + 1; return t(r[i - 1:j])
    def find(s, p, i=1, plain=None):
        if plain and not s.isascii(): s, p = b(s), b(p)   # places are counted in bytes, as sub does
        m = None if plain else pat(p).search(s, int(i) - 1); at = s.find(p, int(i) - 1) if plain else m.start() if m else -1; return None if at < 0 else [at + 1, m.end() if m else at + len(p)]
    def match(s, p): m = pat(p).search(s); return None if not m else list(m.groups()) or m[0]
    def gmatch(s, p):
        return (list(m.groups()) or [m[0]] for m in pat(p).finditer(s))
    def srt(l, f=None):
        import functools; f = f or (lambda a, c: a < c); v = vals(l); v.sort(key=functools.cmp_to_key(lambda a, c: -1 if one(f(a, c)) else 1 if one(f(c, a)) else 0)); [l.set(i + 1, x) for i, x in enumerate(v)]
    def insert(l, *a): l.set(l.n() + 1, a[0]) if len(a) == 1 else ([l.set(i + 1, l.get(i)) for i in range(l.n(), int(a[0]) - 1, -1)], l.set(a[0], a[1]))
    def remove(t, i=None):
        n = t.n(); i = int(i or n); v = t.get(i); [t.set(k, t.get(k + 1)) for k in range(i, n)]; t.set(n, None); return v
    def fmt(f, *a):
        a = [int(v) if isinstance(v, float) and c in 'dxX' else show(v) if c == 's' else v for c, v in zip(re.findall(r'%[+.\d]*([a-zA-Z])', f), a)]; return f % tuple(a)
    def gsub(s, p, r): return list(pat(p).subn(lambda m: r, s))
    return dict(math=T(sqrt=math.sqrt, floor=lambda x: math.floor(x), ceil=lambda x: math.ceil(x), min=min, max=max, abs=abs, huge=1e308), table=T(remove=remove, insert=insert, sort=srt, find=lambda l, x: next((i for i, o in enumerate(vals(l), 1) if o is x or o == x), None), clear=lambda l: l.d.clear(), concat=lambda l, s='': s.join(map(show, vals(l)))),
        string=T(sub=sub, find=find, match=match, gmatch=gmatch, gsub=gsub, format=fmt, byte=lambda s, i=1: (lambda r: r[int(i) - 1] if int(i) <= len(r) else None)(b(s)), upper=str.upper, len=lambda s: len(b(s))),
        ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)), pairs=lambda t: ([k, v] for k, v in list(t.d.items())), type=lambda v: 'nil' if v is None else 'table' if isinstance(v, T) else 'string' if isinstance(v, str) else 'number' if isinstance(v, (int, float)) and not isinstance(v, bool) else 'other',
        pcall=pcall, tostring=show, tonumber=lambda v, b=10: None if not v or not re.fullmatch('[0-9a-fA-F]+' if b != 10 else r'\s*[-+]?(\d+\.?\d*|\.\d+)([eE][-+]?\d+)?\s*', str(v)) else float(v) if b == 10 else float(int(v, int(b))))
def pcall(f, *a):
    try: return [True, one(f(*a))]
    except Exception as e: return [False, str(e)]
RATINGS = []
HEX = []   # leonidacollectibles_hex: one for all modules of a menu
LAYERS = []   # leonidacollectibles_layer, as the last module that was loaded has it
def load(name, **more):
    if name.startswith('leonidacollectibles_about_'): return T(**{'m-vitello': 'High-end supercar.'} if name.endswith('_en') else {'m-vitello': 'Supersportwagen.'}) if name[-2:] in ('en', 'de') else 1 / 0
    G = base(); G['vise'] = T(); G.update(more); G['require'] = lambda n: HEX[-1] if n == 'leonidacollectibles_hex' and HEX else LAYERS[-1] if n == 'leonidacollectibles_layer' and LAYERS and name == 'leonidacollectibles_notice' else LAYERS.append(load(n, vise=G['vise'])) or LAYERS[-1] if n == 'leonidacollectibles_layer' else RATINGS.append(load(n)) or RATINGS[-1] if n == 'leonidacollectibles_ratings' else load(n); return one(Lua(G).run((LIB / f'{name}.luau').read_text(encoding='utf-8'), name))
def about():
    out = {}
    for f in sorted(LIB.glob('leonidacollectibles_cards*.luau')): out.update(dict(re.findall(r'(?m)^(\S+) (.*)$', f.read_text(encoding='utf-8').split('text = "')[1].rsplit('" }', 1)[0].replace('\\n', '\n'))))
    return out
PIC = dict(re.findall(r'(?m)^(\S+) (\S+ \d+ \d+)$', (LIB / 'leonidacollectibles_pictures.luau').read_text(encoding='utf-8').replace('\\n', '\n')))
LOOK = (LIB / 'leonidacollectibles_look.luau').read_text(encoding='utf-8')
def theme(n):
    c = {k: T([float(v) for v in v.split(',')]) for k, v in re.findall(r'(\w+) = \{ ([\d., ]+) \}', re.search(r'    ' + n + r' = \{(.*?)\} \},', LOOK, re.S)[1] + ' }')}; c['fold'] = T(vals(c['track'])[:3] + [0.045]); light = n == 'paper'; c['green'] = T([29.0, 122.0, 62.0, 1.0] if light else [95.0, 211.0, 138.0, 1.0]); c['gold'] = T([143.0, 92.0, 0.0, 1.0] if light else [255.0, 206.0, 84.0, 1.0]); return D(c)
vals_of = lambda t: list(t.d.values())
BINDS = dict(extra_key='F', extra_pad='LS', sort_key='Y', sort_pad='Y', alt_key='SPACE', alt_pad='X', map_key='M', map_list_pad='LT', show_key='V', show_pad='View', sets_key='G', sets_pad='RS', reveal_key='R', reveal_pad='RS', code_key='C', code_pad='LS', teleport_key='T', teleport_pad='RT', left_key='Q', right_key='E', tele_key='T', tele_pad='X', flip_key='N', flip_pad='LS', card_code_key='C', card_code_pad='RS')
KEYS_, PADS_ = ['F', 'SPACE', *'GMVNRCTQEY'], ['X', 'Y', 'LT', 'RT', 'View', 'LS', 'RS']
TYPED = {**{c: c for c in 'abcdefghijklmnopqrstuvwxyz0123456789'}, 'BACK': None, 'RETURN': None}
class Find:   # leonidacollectibles_search itself, with the kit's keyboard as it is described in ui_kit_extras
    def __init__(s, m):
        s.m = m; s.keys, s.down = [], set(); p = m.pressed; low = lambda f, *a: (lambda g: g(*a))(base()['string'].get(f))
        def keyboard(o):
            k = T(value=o.get('value'), max=o.get('max'), on_done=o.get('on_done'), quiet=0, t=0, row=2, col=1, rows=T([T([T(id=c, text=c, u=1, u0=i) for i, c in enumerate(r)]) for r in ('1234567890', 'qwertyuiop', "asdfghjkl'", 'zxcvbnm,.-')] + [T([T(id='shift', text='Shift', u=2, u0=0), T(id='space', text='Space', u=4, u0=2), T(id='delete', text='Delete', u=2, u0=6), T(id='done', text='Done', u=2, u0=8)])]))
            def put(c): v = k.get('value'); len(v) < k.get('max') and k.set('value', v + (c.upper() if v == '' else c))
            def update(self, dt):
                if s.down: k.set('quiet', 0.3)
                while s.keys:
                    c = s.keys.pop(0); k.set('quiet', 0.3)
                    if c == 'RETURN': k.get('on_done')(k.get('value')); return False
                    if c == 'ESCAPE': o.get('on_cancel') and o.get('on_cancel')(); k.get('on_cancel') and k.get('on_cancel')(); return False
                    if c == 'BACK': k.set('value', k.get('value')[:-1])
                    else: put(c)
                if k.get('quiet') > 0: k.set('quiet', k.get('quiet') - dt); return True
                r = lambda: vals(k.get('rows').get(k.get('row'))); on = lambda a: p.get(a) is True
                if on('left') or on('right'): k.set('col', (k.get('col') - 1 + (1 if on('right') else -1)) % len(r()) + 1)
                elif on('up') or on('down'): k.set('row', (k.get('row') - 1 + (1 if on('down') else -1)) % 5 + 1); k.set('col', min(k.get('col'), len(r())))
                elif on('accept'):
                    c = r()[k.get('col') - 1].get('id')
                    if c == 'done': k.get('on_done')(k.get('value')); return False
                    k.set('value', k.get('value')[:-1]) if c == 'delete' else put(' ' if c == 'space' else c)
                elif on('alt'): k.set('value', k.get('value')[:-1])
                elif on('extra'): k.get('on_done')(k.get('value')); return False
                elif on('back'): k.get('on_cancel')(); return False
                return True
            k.set('update', update); return k
        x = (LIB / 'leonidacollectibles_search.luau').read_text(encoding='utf-8')
        x = re.sub(r' :: (?:any|string|\{ any \})', '', x); x = re.sub(r'(?m)^(local [\w, ]+?): [^=\n]+(?: = |$)', lambda q: q[1] + (' = ' if q[0].endswith('= ') else ''), x)
        x = x.replace('{ { any } }, ranks: { { number } }', 'X'); x = re.sub(r'(?m)^local best.*$', 'local best, ranks = { {}, {} }, { {}, {} }', x); x = re.sub(r'(\w+): (?:\(any\) -> boolean|\(string\) -> \(\)|\{ any \}|any|string|number|boolean)\??(?=[,)])', r'\1', x); x = re.sub(r'\): (?:any|string|number|boolean|\{ any \})\??\n', ')\n', x)
        x = re.sub(r'(?m)^(\s*local shown): string', r'\1', x); x = x.replace('ranks[which][k] // 1e7', 'math.floor(ranks[which][k] / 1e7)')
        G = base(); tb = G['table']; tb.set('clone', lambda q: D(dict(q.d))); tb.set('unpack', lambda q, i=1, j=None: [q.get(k) for k in range(1, int(j) + 1)]); G['string'].set('lower', str.lower); st = G['string']; old = st.get('gsub'); st.set('gsub', lambda a, q, r: old(a, r'%-' if q == '%-' else q, r))
        inp = T(is_down=lambda k: k in s.down, just_pressed=lambda k: k in s.keys, pad_is_down=lambda k: False); texts = load('leonidacollectibles_texts')
        G['vise'] = T(input=inp); state = T(pressed=p); G['require'] = lambda n: T(keyboard=keyboard, draw=T(), input=T(state=state, device=lambda: m.device)) if n == 'leonidacollectibles_ui' else T(colours=T()) if n == 'leonidacollectibles_look' else STAND_INS.get(n, texts)
        s.t = one(Lua(G).run(x, 'search')); s.cat = s.t.get('cat')
    def use(s):
        m = s.m; piece = lambda typed, g, add: [add(T(id=f'x-piece{i}', name=n, cat=m.hats, x=0, y=0, z=0, dist=9e6, garment=True, nowhere=True, tag='Mid 1 +2', state='open', note='Closest store: Mid 1.'), False) for i, n in enumerate(('3 Hole Ski Mask (Black)', '3 Hole Ski Mask (Red)', 'Straw Hat')) if all(texts_fits(n.lower(), w) for w in typed.split())]
        texts_fits = lambda n, w: one(load_texts().get('fits')(n, w)); m.hats = T(id='hats', name='Masks and Bandanas', one='Piece', spots=T(), wear=True)
        s.t.get('use')(T(L=m.L, F=m.host['F'], log=lambda x: None, lists=T([c for c in vals_of(m.lists)]), found=m.found, vague=lambda x: False, distance=lambda x: x.get('dist'), where=lambda x: '', fold=lambda x: x, peek=m.L, english=T(), folds=m.folds, clothes=T(groups=1, find=piece), hidden=lambda c, x=None: bool(c.get('missions')), wide=lambda: True, screen=T()))
    def type(s, text):
        for c in text: s.keys.append(c); s.down = {c.upper()}; s.m.tick(); s.down = set(); s.m.tick()
        s.settle()
    def settle(s): [s.m.tick() for _ in range(60)]
    def done(s): s.keys.append('RETURN'); s.down = {'RETURN'}; s.m.tick(); s.down = set(); s.settle(); s.m.frame()
TX = []
OFFICIAL = dict(l.split(' ') for l in re.findall(r'"([^"]+)"', (LIB / 'leonidacollectibles_official.luau').read_text(encoding='utf-8'))[0].split('\\n') if l); SPLIT = load('leonidacollectibles_described')
def load_texts(): TX or TX.append(load('leonidacollectibles_texts')); return TX[0]
def settings():   # the real ones, out of the main script
    t = (HERE.parent / 'scripts/leonidacollectibles.luau').read_text(encoding='utf-8'); t = 'local SETTINGS = {' + t.split('local SETTINGS: { any } = {')[1].split('\n}\ndo\n')[0] + '\n}\nreturn SETTINGS'
    G = base(); G.update(LOOK=T(choices=T([T([n, n.capitalize()]) for n in ('vice', 'tide', 'dusk', 'paper', 'night', 'ember')])), SPEAK=T(choices=lambda t: (t.set(3, T(["es", "Español"])), t.set(4, T(["de", "Deutsch"])), t)[-1])); s = one(Lua(G).run(t, 'settings')); m = (LIB / 'leonidacollectibles_merge.luau').read_text(encoding='utf-8').split('-- For a new set of markers')[0].replace(': { any }', '') + 'return merge'; one(Lua(base()).run(m, 'merge')).get('add')(s); return s
NAMED = [('Menu Guide', dict(legend=True, fixed=True, icon='discover')), ('Menu Categories', dict(cat='x-pages', fixed=True)), ('Icon Colors', dict(page='Icon Colors', fixed=True)), ('Setup', dict(action='setup')), ('Combined Subcategories', dict(page='Combined Subcategories', fixed=True)), ('Check for Updates', dict(action='newest')), ('Leonida Collectibles', dict(fixed=True, version='1.5.1')), ('Fluxer', dict(action='fluxer')), ('Sessions', dict(page='Sessions', fixed=True)), ('Everything for 100%', dict(action='all')), ('Clear the Map', dict(action='clear')), ('Restore Last Selection', dict(action='restore')),
    ('Reset Settings', dict(action='reset')), ('Based on Save Garage', dict(fixed=True)), ('Based on CompletionistVI', dict(fixed=True)), ('Report a Problem', dict(action='report', notes=T([T(['i', 'How it works', 'Press the button here.'])])))]
class Menu:
    how = 'near'
    def __init__(s, theme_name='vice', lang=lambda w: w, w=1920, h=1080, pages=None, **set_):
        s.pressed, s.held, s.log, s.ops, s.clip, s.asking, s.size = T(), T(), [], [], [], None, (w, h); s.at, s.page, s.line, s.cat, s.open_line, s.list, s.spot, s.filter = 'line', 1, 1, None, None, T(), 1, 1
        s.found, s.shades, s.revealed, s.target, s.device = T(), {}, T(), None, 'keyboard'; s.set = T(hint=0, story=True, titles=False, teleport=False); s.set.d.update(set_); s.set.set('theme', theme_name); s.lists, s.L = T(), lang
        s.hit, s.down = set(), set(); s.hex = load('leonidacollectibles_hex', vise=T(input=T(is_down=lambda k: k in s.down, just_pressed=lambda k: k in s.hit))); HEX.append(s.hex)
        s.linked, s.missions, s.words, s.folds = load('leonidacollectibles_linked'), load('leonidacollectibles_missions'), about(), load('leonidacollectibles_folds'); s.rolling = False; s.cars = load('leonidacollectibles_vehicles'); s.cars.get('load')(s.set, s.set); s.make_lists(); s.find = Find(s); s.pages = pages or s.make_pages()
        F = lambda f, *a: fmt_(lang(f), *a); fmt_ = base()['string'].get('format')
        s.missions.get('use')(T(found=s.found, read=lambda *a: 1 if s.done(a[2]) else 0, task=lambda c: False, set=s.set, F=F)); s.missions.get('look')()
        NAMES = dict(sets='G', up='Arrows', down='Arrows', left='Arrows', right='Arrows', accept='Enter', back='Backspace', alt='Space', extra='F', sort='Y', tab_left='Q', tab_right='E', map='M', show='V', next='N', reveal='R', code='C', teleport='T')
        PAD = dict(sets='RS', up='D-pad', accept='A', back='B', alt='X', extra='LS', sort='Y', tab_left='LB', tab_right='RB', map='LT', show='View', next='RS', reveal='RS', code='LS', teleport='RT')
        PS = dict(sets='R3', up='D-pad', accept='\u00d7', back='O', alt='Square', extra='L3', sort='Triangle', tab_left='L1', tab_right='R1', map='L2', show='Share', next='R3', reveal='R3', code='L3', teleport='R2')
        state = T(pressed=s.pressed, held=s.held); I = T(state=state, pressed=lambda a: s.pressed.get(a) is True, held=lambda a: s.held.get(a) is not None, device=lambda: s.device, set_device=lambda d: setattr(s, 'device', 'pad' if d == 'pad' else 'keyboard'), name=lambda a: (PS if getattr(s, 'ps', False) else PAD if s.device == 'pad' else NAMES).get(a, a))
        ART = (LIB / 'leonidacollectibles_art.luau').read_text(encoding='utf-8'); n = {k: int(v) for k, v in re.findall(r'\b(w|h|cell|cols) = (\d+)', ART)}; art = T(names=T(re.findall(r'^\s+"(\w+)"', ART, re.M)), **n)
        say = lambda name: lambda *a: s.log.append((name,) + tuple(x.get('id') if isinstance(x, T) else x for x in a))
        color = lambda i: T([255.0, 120.0, 209.0]) if hash_(i) % 3 == 0 else T([94.0, 200.0, 250.0]) if hash_(i) % 3 == 1 else T([255.0, 190.0, 90.0]); hash_ = lambda i: sum(map(ord, i))
        def go(x): s.target = x; s.log.append(('route', x.get('id')))
        def code(x): s.revealed.set(x.get('id'), None if s.revealed.get(x.get('id')) else True)
        def tick(x, all_): s.asking = T(on=not one(s.linked.get('got')(x.get('id'), s.found)), name=x.get('name'), what=vals(all_) if all_ else [x])
        def filt(i):
            if s.is_cars(): s.set.set('car_filter', i)
            else: s.filter = i
            s.spot = 1; s.folds.set('last', None); s.cat and s.build()
        def shade(cat, view): i = cat.get('id'); s.shades.pop(i, None) if i in s.shades else s.shades.__setitem__(i, view)
        def pick(i): s.spot = int(i); s.spot += 1 if s.list.get(s.spot) and s.list.get(s.spot).get('head') and not s.list.get(s.spot).get('fold') and s.list.get(s.spot + 1) else 0
        def picture(i): p = PIC.get(i); return [f'leonidacollectibles_game/{p.split()[0]}.jpg', *map(float, p.split()[1:])] if p else None
        def row(l, on): return T(label=lang(l.get('name')), value=lang(l.get('value') or '-'), icon=l.get('icon') or l.get('cat') or 'check', on=on, part=None if l.get('set') else l.get('part'), done=l.get('done'), set=l.get('set') is not None, tint=None)
        def go_to(p, l): s.log.append(('go', p.get('name'), l and l.get('name'))); s.shut(); s.page = vals(s.pages).index(p) + 1; s.line = vals(p.get('lines')).index(l) + 1 if l else 1
        def ui(name): return lambda *a: s.op(name, a)
        s.counts = load('leonidacollectibles_counts'); s.counts.get('use')(T(lists=s.lists, found=s.found, ticked=T(), linked=s.linked, L=lang, F=F, read=lambda i: i not in ('gym',), key=lambda: I.get('name')('alt'), gangs=lambda: 0))
        s.binds = load('leonidacollectibles_binds'); [s.set.set(i, v) for i, v in dict(key='F3', pad='down', near_key='off', near_pad='up', hover_key='H', hover_pad='right', mark_key='Y', map_pad=True, icons_key='J', icons_pad='sticks', **BINDS).items() if s.set.get(i) is None]
        def rebind(x, by): c = [q.get(1) for q in vals(x.get('choices'))]; s.set.set(x.get('id'), c[(c.index(s.set.get(x.get('id'))) + int(by)) % len(c)]); s.binds.get('refresh')()
        opt = lambda i, *c: T(id=i, hint='What ' + i + ' does.', choices=T([T([v, n]) for v, n in c])); F3 = [('F3', 'F3'), ('F7', 'F7'), ('F12', 'F12')]; way = [(w, 'R3 + ' + w.capitalize()) for w in ('down', 'up', 'left', 'right')]; off = [('off', 'Off')]
        s.keys_now, s.pad_now = set(), set(); s.binds.get('use')(T(set=s.set, change=rebind, pick=lambda i, v: (s.set.set(i, v), s.binds.get('refresh')()), keys=T(key=lambda n: n in s.keys_now, pad=lambda n: n in s.pad_now, L=lang, F=F, name=lambda i, v: one(s.binds.get('listen').get('label')(i, v)), say=lambda x: s.wide.get('say')(x)), settings=T([opt('key', *F3), opt('near_key', *off, *F3), opt('pad', *way), opt('near_pad', *off, *way), opt('hover_key', ('H', 'H'), ('F12', 'F12'), *off), opt('hover_pad', *way[2:], *off), opt('mark_key', ('Y', 'Y'), ('K', 'K'), *off), opt('map_pad', (True, 'Y'), ('LS', 'LS'), (False, 'Off')), opt('icons_key', ('J', 'J'), ('K', 'K'), *off), opt('icons_pad', ('sticks', 'L3 + R3'), ('LS', 'LS'), *off), *[opt(i, *[(v, v) for v in (KEYS_ if i.endswith('_key') else PADS_)], *off) for i in BINDS]])))
        s.only = {}; s.near = load('leonidacollectibles_near'); s.near.get('use')(T(all=T([c for c in vals_of(s.lists) if c.get('id') not in ('vehicle',)]), found=s.found)); s.version = 0
        s.needs = load('leonidacollectibles_jobs'); s.marks = {}; s.needs.get('use')(T(lists=D({i: s.lists.get(i) or T() for i in ('gang', 'bank', 'payday', 'smash', 'stickup', 'drivethru')}), found=s.found, L=lang, F=F, language=lambda: 'en', stat=lambda b, o, q: float(s.marks.get((int(b), int(o), int(q)), 0)), flags=lambda o: float(s.marks.get(int(o), 0))))
        host = s.host = dict(setup=lambda: None, setup_draw=lambda *a: None, unwarn=lambda: s.log.append(('unwarn',)), menu_key=lambda: 'F3', need=lambda x: None, warn=lambda i: None, words=lambda i, t: t, missed=T(text=lambda x: one(s.missed.get('text')(x)) if False else x.get('what'), notes=lambda x: None, steps=lambda x: None, about=lambda x: None, way=lambda x: None, now=lambda x: 'open now', late=lambda x: False), needs=s.needs, pad_name=lambda n: n, binds=s.binds, action=lambda l: s.log.append(('action', l.get('name'))), set_to=lambda l, by: s.choose(l.get('set'), int(by)), rgb=lambda n: T([10.0, 200.0, 90.0]), others=lambda x, go=None: s.near.get('others')(x, 3, go), no_set=lambda n: re.sub(r'^Set: [^.]*\. ?', '', n), version=lambda: s.version, here=lambda: [0.0, 0.0], close=s.close, counts=s.counts, cars=s.cars, list=lambda: s.list, capitals=str.upper, folds=s.folds, mask=s.missions.get('mask'), set=s.set, art=art, linked=s.linked, Input=I, missions=s.missions, search=s.find.t, PAGES=s.pages, lists=s.lists, found=s.found, stats=load('leonidacollectibles_stats'), revealed=s.revealed, C=theme(theme_name), L=lang, F=F,
            distance=lambda x, *_: x.get('dist'), where=lambda x: '' if x.get('nowhere') else f"{x.get('dist') / 1000:.1f} km NW", vague=lambda x: False, by_set=lambda on, c: s.set.set(c.get('id') + '_sets', on), nearest=lambda c, *_: next((x for x in vals(c.get('spots')) if not s.found.get(x.get('id'))), None),
            map_all=lambda page: s.calls.append('map_all') if hasattr(s, 'calls') else None, all_mapped=lambda page: False, can_map=lambda c: not c.get('mixed') and not c.get('missions'), on_map=lambda c: s.shades.get(c.get('id')) == s.filter, going=lambda x: s.target is x and x is not None, areas=lambda x: T([T(id=x.get('id'), cat=x.get('cat'), x=float(100 * i), y=5.0, z=1.0, dist=900.0 + 1300 * i) for i in range(int(x.get('areas')))]), area=lambda x, to=None: s.log.append(('area', x.get('id'), to and to.get('x'))) or (to and [x.set(k, to.get(k)) for k in 'xyz'] and None) or setattr(s, 'target', x), set_target=go, drop_target=lambda: setattr(s, 'target', None), build=s.build, mark=lambda x: 'auto' if s.found.get(x.get('id')) else None, tracking=lambda i: T(['i', 'Automatically marks as collected', 'How it ticks.']), recorded=lambda x: x.get('key') is not None,
            icon=lambda l: l.get('icon') or l.get('cat') or 'check', ready=lambda f, x, y: True, line_row=row, inner_row=lambda n, on: row(s.pages.get(s.page).get('lines').get(1), on) if s.cat is None else (lambda q: T(label=lang(q.get('name')), value='', icon='check', on=on))(vals(s.cat.get('spots'))[int(n) - 1]), fold=lambda: [0, 0], row=lambda: s.line, tick=tick, rolling=lambda: s.device == 'pad' and s.rolling, parts=lambda p: [0.82, 0.553] if p.get('tab') else [None, 0.4] if p.get('name') in ('Trophies', 'Clothing', 'Missables') else [], avg=lambda p, which, g=None: 0.33 if which == 'green' else 0.44, all=lambda: s.set.get('complete') is not False, overall=lambda: [0.687, 0.5512], go=go_to, old=s.old, asking=lambda: s.asking, at=lambda: s.at, to=lambda w: setattr(s, 'at', w), said=lambda r: None,
            state=lambda: [s.page, s.line, s.cat, s.list, s.spot, s.which()], open_line=lambda: s.open_line, open=s.open, shut=s.shut, line=lambda i: setattr(s, 'line', int(i)), pick=pick, filter=filt, map=shade, mapped=lambda i: i in s.shades if hasattr(s, 'shades') else False, page_mapped=lambda page: {'Crime': 'some', 'Activities': True, 'Settings': None, 'Trophies': None}.get(page.get('name'), False), shown=lambda i: i in s.shades, shaded=lambda x: False, touring=lambda: False, show_code=code, teleport=lambda x: say('teleport')(x),
            order=lambda c: None if c is None or c.get('fixed') or c.get('missions') or c is s.find.cat or one(s.cars.get('on')(c)) else {'near': 'Closest', 'name': 'Name'}[s.how], sort=lambda: (setattr(s, 'how', 'name' if s.how == 'near' else 'near'), setattr(s, 'spot', 1), s.build()) and None, sorting=lambda p: False,
            picture=picture, split=lambda i, text, note, is_note: list(SPLIT(OFFICIAL.get(i), text, note, is_note)), unique=lambda i, L, what=None: s.only.get((i, what)), clue=lambda i: s.words.get(i, ' ')[1:].replace('\\"', '"'), colour=color, xbox=lambda: s.device == 'pad' and not getattr(s, 'ps', False), title=lambda p, short=None: (lambda n: lang('Tab: ' + n) if short and lang('Tab: ' + n) != 'Tab: ' + n else lang(n))(p.get('name')), page_icon=lambda p: 'nextup', pages_n=lambda: s.pages.n())
        v = T(ui=T(viewport_size=lambda: [float(w), float(h)], measure_text_px=lambda t, size, weight=0: [FONTS[int(weight or 0)].of(t, size), size], **{n: ui(n) for n in ('draw_rect', 'draw_line', 'draw_rect_gradient', 'draw_text_px', 'draw_image', 'push_clip_rect', 'pop_clip_rect')}), perf=T(now_ms=lambda: s.now)); s.now = 0.0
        s.find.use(); s.vise = v; s.wide = load('leonidacollectibles_wide', vise=v); s.hosted = D(host); s.wide.get('use')(s.hosted); s.cars.get('use')(T(set=s.set, found=s.found, linked=s.linked, L=lang, keep=say('kept'), by_name=lambda l, c: (lambda v: [l.set(i + 1, x) for i, x in enumerate(v)])(sorted(vals(l), key=lambda x: x.get('name'))))); s.frame(); s.tick()
    def done(s, code): return code in s.known
    def make_lists(s):
        acts = (LIB / 'leonidacollectibles_activities.luau').read_text(encoding='utf-8'); names = s.linked.get('names')
        def cat(id_, name, rows, **k):
            c = T(id=id_, name=name, one=name, spots=T(), found=0, total=len(rows), **k)
            for i, (sid, n) in enumerate(rows): c.get('spots').set(i + 1, T(id=sid, name=n, cat=c, note='', dist=240.0 + i * 37, x=1.0, y=2.0, z=3.0, nowhere=False))
            s.lists.set(id_, c); return c
        watches = re.findall(r'^\{ "(watch-[^"]+)"', acts, re.M); cat('watch', 'Luxury Watches', [(i, names.get(i) or i) for i in watches])
        cat('playlist', 'Playlists', [(i, names.get(i)) for i in re.findall(r'^\{ "(playlist-[^"]+)"', acts, re.M)])
        part = (LIB / 'leonidacollectibles_lists.luau').read_text(encoding='utf-8').split('id = "vehicle"')[1].split('\n{ id = ')[0]; c = cat('vehicle', 'Vehicles', [(i, n.replace('\\"', '"')) for i, n in re.findall(r'^\{ "([^"]+)", "((?:[^"\\]|\\.)*)"', part, re.M)]); [x.set('nowhere', True) for x in vals(c.get('spots'))]; [s.found.set(x.get('id'), True) for i, x in enumerate(vals(c.get('spots'))) if i % 4]
        cards = re.findall(r'^\{ "(c-[^"]+)",.*?"((?:[^"\\]|\\.)*)".*note = "(Set: [^"]+)"', (LIB / 'leonidacollectibles_data.luau').read_text(encoding='utf-8'), re.M); c = cat('card', 'Trading Cards', [(i, n.replace('\\"', '"')) for i, n, _ in cards]); [c.get('spots').get(k + 1).set('note', t) for k, (_, _, t) in enumerate(cards)]; [s.found.set(i, True) for k, (i, _, t) in enumerate(cards) if k % 3 == 0 or 'Backyard' in t]
        gyms = cat('gym', 'Gyms', [(f'gym-{i}', f'Gym number {i} with a rather long name for its row to see where it is cut, near the beach') for i in range(5)]); gyms.get('spots').get(1).set('code', '4827'); gyms.get('spots').get(1).set('note', 'Go in at the back.'); gyms.get('spots').get(2).set('key', 1)
        for c in vals(s.missions.get('cats')): s.lists.set(c.get('id'), c)
        s.known = {o for c in vals(s.missions.get('cats')) for x in vals(c.get('spots'))[:47] for o in vals(x.get('owners'))}
        for i in watches[:9]: s.found.set(i, True)
        s.linked.get('spread')(s.found)
    def make_pages(s):
        c = lambda n, of: T(n=n, of=of, part=n / of, known=True)
        def ln(name, cat, group, green, gold, **k): return T(name=name, cat=cat, group=group, green=green and c(*green), gold=c(*gold), value='%d/%d' % (green or gold), part=0.5, hint=k.pop('hint', 'What this list is about, in one line.'), **k)
        many = lambda: [ln('Story', 'mission', 1, (47, 97), (47, 97)), ln('Optional Tasks', 'task', 1, (31, 100), (80, 264)), ln('Luxury Watches', 'watch', 2, None, (9, 34)), ln('Playlists', 'playlist', 2, (1, 2), (1, 2), hint='The Sniper of La Perle: scan all 4 posters. The Vault Radio: scan any 1 of the 3 posters in The Vault nightclub.'), ln('Vehicles', 'vehicle', 2, (200, 200), (214, 282)), ln('Trading Cards', 'card', 2, (4, 15), (336, 480), units=T(['sets', 'cards'])), ln('Gyms', 'gym', 2, None, (2, 5)), ln('Vaults Hit', None, 2, (3, 8), (3, 8)), ln('Vehicles Fenced', None, 2, (104000, 200000), (104000, 200000), money=True), ln('Garages', 'gym', 2, None, (2, 5))]
        plain_ = T([T(name=f'Setting {i}', set=T(id=f's{i}'), value='On', hint='What this setting does, in a sentence that may well be longer than one line of the details.', part=0) for i in range(30)] + [T(name='Keybinds', page='Keybinds', value='', hint='Every key.', part=0)])
        real = [c for c in vals(settings()) if not (c.get('id').endswith(('key', 'pad')))]; [s.set.set(c.get('id'), c.get('start')) for c in real if s.set.get(c.get('id')) is None]
        sets = T([T(name=n, hint='What this line does, in one sentence.', value='', **k) for n, k in NAMED] + [T(name=c.get('name'), hint=c.get('hint'), set=c, value='') for c in real])
        tabs = ['Story & Tasks', 'Crime', 'Activities', 'Vehicles & Weapons', 'Nature & Sea', 'Collectibles']; first = [T(first=True, name='Search', hint='Find any spot.', action='search'), T(first=True, name='Note', note=True, hint='Hidden.')]
        return T([T(name=n, tab=n in tabs, next=n == 'What Next', binds=True if n == 'Settings' else None, lines=T(first + many()[2:]) if n == 'What Next' else sets if n == 'Settings' else plain_ if n == 'Trophies' else T(many() if n != 'Collectibles' else many() + many()[2:]) if n in tabs else T(many()[2:])) for n in ['What Next', *tabs, 'Missables', 'Clothing', 'Trophies', 'Settings']])
    def choose(s, c, by): v = [q.get(1) for q in vals(c.get('choices'))]; s.set.set(c.get('id'), v[(v.index(s.set.get(c.get('id'))) + by) % len(v)]); s.log.append(('set', c.get('id'), s.set.get(c.get('id'))))
    def is_cars(s): return bool(s.cat) and s.cat.get('id') == 'vehicle'
    def which(s): return s.set.get('car_filter') if s.is_cars() else s.filter
    def build(s, *_):
        c = s.cat; l = s.list; f = s.which()
        if c is s.find.cat: s.find.t.get('rows')(l, s.wide.get('reach')); s.spot = max(1, min(s.spot, l.n())); return
        if c.get('missions'): s.missions.get('rows')(c, s.filter, l); s.spot = 2 if s.at == 'spot' and l.n() > 1 and s.spot == 1 else s.spot; return
        l.d.clear(); [l.set(i + 1, x) for i, x in enumerate(x for x in vals(c.get('spots')) if f == 3 or bool(one(s.linked.get('got')(x.get('id'), s.found))) == (f == 2))]; s.linked.get('once')(l); [s.folds.get('off').set(k, True if s.set.get(k + '_sets') is False else None) for k in ['card'] + vals(s.folds.get('ids'))]; at = None
        if s.is_cars(): s.cars.get('rows')(l, c)
        if one(s.folds.get('on')(c)): at = one(s.folds.get('rows')(c, l, s.found))
        s.spot = max(1, min(int(at or s.spot), l.n()))
    def open(s, cat, line): s.cat, s.open_line, s.at, s.spot = cat, line, 'spot', 1; s.build()
    def shut(s, *_): s.cat, s.open_line, s.at = None, None, 'line'
    def old(s, dt):
        if s.find.t.get('wanted'):
            if not s.find.t.get('done'): s.find.t.get('step')(); return True
            s.find.t.set('wanted', False); s.shut(); s.open(s.find.cat, s.pages.get(s.page).get('lines').get(s.line)); return True
        k = [a for a, v in s.pressed.d.items() if v]; s.log.append(('old', *k))
        if s.asking:
            if 'accept' in k: [s.found.set(x.get('id'), True if s.asking.get('on') else None) for x in s.asking.get('what')]; s.linked.get('spread')(s.found); s.asking = None; s.build()
            elif 'back' in k: s.asking = None
        elif 'tab_right' in k or 'tab_left' in k: s.shut(); s.page, s.line = (s.page - 1 + (1 if 'tab_right' in k else -1)) % s.pages.n() + 1, 1
        elif 'down' in k or 'up' in k: s.line = (s.line - 1 + (1 if 'down' in k else -1)) % s.pages.get(s.page).get('lines').n() + 1
        elif 'back' in k: return False
        return True
    def close(s, c, again=None):
        near = sorted((x for x in vals(c.get('spots')) if not s.found.get(x.get('id')) and not x.get('nowhere')), key=lambda x: x.get('dist'))[:9]
        return T([T(spot=x, far=x.get('dist')) for x in near])
    def op(s, name, a):
        a = [v for v in a]
        if name == 'push_clip_rect': s.clip.append(a)
        elif name == 'pop_clip_rect': s.clip.pop()
        s.ops.append((name, a)); return True
    def type(s, *keys):   # on a real keyboard
        for k in keys: s.hit.add(k); s.tick(); s.hit.clear(); s.tick()
        s.frame()
    def tick(s, dt=1 / 60): s.counts.get('tick')(dt); keep = one(s.wide.get('update')(dt)); (s.wide.get('model') is None and s.wide.get('show')(), s.wide.get('show')(), s.wide.get('tick')(dt)); return keep   # the first page is made one tick after opening is not False
    def frame(s): s.now += 200.0; s.ops = []; s.wide.get('frame')(); assert not s.clip, 'a clip is left'; return s.ops
    def press(s, *keys, frames=True):
        s.open_ = True
        for a in keys:
            s.pressed.set(a, True); s.held.set(a, 0); s.open_ = s.tick(); s.pressed.d.clear(); s.held.d.clear(); [s.tick() for _ in range(8)]
        s.frame(); return s.open_
    def texts(s): return [a[2] for n, a in s.ops if n == 'draw_text_px']
    def picked(s): return s.list.get(s.spot)
    def page_html(s, name, scale=1):
        w, h = s.size; o, depth = [], []
        c = lambda r, g, b, a: f'rgba({r * 255:.0f},{g * 255:.0f},{b * 255:.0f},{a:.3f})'
        for n, a in s.ops:
            if n == 'push_clip_rect': o.append(f'<div style="position:absolute;overflow:hidden;left:{a[0]:.2f}px;top:{a[1]:.2f}px;width:{a[2]:.2f}px;height:{a[3]:.2f}px"><div style="position:absolute;left:{-a[0]:.2f}px;top:{-a[1]:.2f}px">')
            elif n == 'pop_clip_rect': o.append('</div></div>')
            elif n == 'draw_rect': o.append(f'<div style="position:absolute;left:{a[0]:.2f}px;top:{a[1]:.2f}px;width:{a[2]:.2f}px;height:{a[3]:.2f}px;background:{c(*a[4:8])};border-radius:{a[8]:.1f}px"></div>')
            elif n == 'draw_line': d = math.dist(a[:2], a[2:4]); o.append(f'<div style="position:absolute;left:{a[0]:.2f}px;top:{a[1] - a[8] / 2:.2f}px;width:{d:.2f}px;height:{a[8]:.2f}px;background:{c(*a[4:8])};transform-origin:0 50%;transform:rotate({math.atan2(a[3] - a[1], a[2] - a[0])}rad)"></div>')
            elif n == 'draw_rect_gradient': o.append(f'<div style="position:absolute;left:{a[0]:.2f}px;top:{a[1]:.2f}px;width:{a[2]:.2f}px;height:{a[3]:.2f}px;background:linear-gradient({"to bottom" if a[12] else "to right"},{c(*a[4:8])},{c(*a[8:12])})"></div>')
            elif n == 'draw_text_px': x = {0: '', 1: 'transform:translateX(-50%);', 2: 'transform:translateX(-100%);'}[int(a[9])]; o.append(f'<div style="position:absolute;white-space:pre;left:{a[0]:.2f}px;top:{a[1]:.2f}px;{x}font:{(400, 600, 700)[int(a[8])]} {a[3] / 1.33:.2f}px/1.33 \'Segoe UI\';color:{c(*a[4:8])}">{html.escape(a[2])}</div>')
            elif n == 'draw_image' and 'lib/' in a[0]: o.append(f'<div style="position:absolute;left:{a[1]:.2f}px;top:{a[2]:.2f}px;width:{a[3]:.2f}px;height:{a[4]:.2f}px;background:{c(*a[5:9])};-webkit-mask:url({a[0][4:]}) 0 0/100% 100%"></div>')
            elif n == 'draw_image': o.append(f'<img src="file:///{str(Path(PICS).resolve()).replace(chr(92), '/')}/{a[0].split("/")[-1]}" style="position:absolute;left:{a[1]:.2f}px;top:{a[2]:.2f}px;width:{a[3]:.2f}px;height:{a[4]:.2f}px;opacity:{a[8]:.2f}">')
        (OUT / f'{name}.html').write_text(f'<!doctype html><meta charset=utf-8><body style="margin:0;width:{w}px;height:{h}px;position:relative;overflow:hidden;background:linear-gradient(120deg,#47637a,#c98a6a)">' + ''.join(o), encoding='utf-8')
    def inside(s):   # nothing outside the panel, no text over the edge of its column
        w, h = s.size; k = min(w / 1920, h / 1080); pw = max(a[0] + a[2] for n, a in s.ops if n == 'draw_rect') / k - s.ops[0][1][0] / k; assert 1486 < pw <= 1893, pw; x0, y0 = (w - pw * k) / 2 - 1, (h - 836 * k) / 2 - 1; e = 5 * k; clip = []
        for n, a in s.ops:
            if n == 'push_clip_rect': clip.append(a)
            elif n == 'pop_clip_rect': clip.pop()
            elif not clip and n in ('draw_rect', 'draw_rect_gradient', 'draw_text_px'):
                if n != 'draw_text_px': x, y, ww, hh = a[:4]
                else: ww = FONTS[int(a[8])].of(a[2], a[3]); x, y, hh = a[0] - ww * int(a[9]) / 2, a[1], a[3]
                assert x >= x0 - 1 and y >= y0 - e and x + ww <= w - x0 + 1 and y + hh <= h - y0 + 1 + e, (n, a, ww)
def test_keys():
    m = Menu(watch_sets=False); m.press('tab_right', 'tab_right'); assert m.page == 3 and m.cat.get('id') == 'mission' and m.at == 'line'
    m.press('down', 'down'); assert m.line == 3 and m.cat.get('id') == 'watch' and m.wide.get('focus') == 'lists' and '25' not in m.texts()
    m.press('accept'); assert m.at == 'spot' and m.spot == 1; m.press('right', 'down'); assert m.spot == 2, m.spot
    m.press('left'); assert m.at == 'line'; m.press('left'); assert m.wide.get('model').get('focus') == 'cats' and 'Search' in m.texts() and m.page == 3; m.press('right'); assert m.at == 'line' and m.line == 3; m.press('right', 'up', 'accept'); first = m.picked(); assert m.target is first and 'Remove route' in m.texts() and 'Set route' not in m.texts()
    m.press('accept'); assert m.target is None; m.press('map'); assert m.shades == {'watch': 1} and 'Off the map' in m.texts(); m.press('map'); assert m.shades == {}
    n = m.list.n(); m.press('alt'); assert m.asking and 'Cancel' in m.texts(); m.press('back'); assert not m.asking and m.list.n() == n; m.press('alt', 'accept'); assert m.list.n() == n - 1 and m.found.get(first.get('id'))
    m.press('show'); assert m.filter == 2 and m.list.n() == 34 - (n - 1); m.press('show', 'back'); assert m.at == 'line' and m.filter == 3; m.press('show', 'back'); assert m.press('back') is False
def test_teleport_only_when_on():
    m = Menu(); m.press('tab_right', 'tab_right', 'down', 'down', 'accept', 'teleport', 'teleport'); assert not m.log or all(x[0] != 'teleport' for x in m.log); assert not any('eleport' in t for t in m.texts())
    m = Menu(teleport=True); m.press('tab_right', 'tab_right', 'down', 'down', 'accept', 'accept', 'down', 'teleport'); assert 'Press again to teleport' in m.texts() and all(x[0] != 'teleport' for x in m.log)
    m.press('down', 'teleport'); assert all(x[0] != 'teleport' for x in m.log); assert m.press('teleport') is False and m.log[-1] == ('teleport', m.picked().get('id'))
    m = Menu(teleport=True); m.press('tab_right', 'tab_right', 'down', 'down', 'accept', 'teleport'); [m.tick(0.5) for _ in range(9)]; assert m.press('teleport') is not False
def test_locations():   # of an entry with several: a list on its page, the closest first. Right goes into it, Enter sets the route to the picked one, Left comes back
    m = Menu(); m.press('tab_right', 'tab_right', 'down', 'down', 'down', 'accept'); s = m.picked(); t = m.texts(); n = sum(x.startswith('Location ') for x in t); assert n > 1 and f'{n} locations' in t and 'LOCATIONS' in t and 'Locations' in t, t
    m.press('right'); L = m.wide.get('loc'); assert L.get('on') is True and L.get('at') == 1 and 'Locations' not in m.texts(); m.press('down', 'accept'); here = L.get('list').get(2); assert m.target is here and m.picked() is s and 'Remove route' in m.texts(), m.texts(); m.press('accept'); assert m.target is None
    [m.press('down') for _ in range(n - 1)]; assert L.get('at') == 1; m.press('up'); assert L.get('at') == n; m.press('left'); assert L.get('on') is False and m.at == 'spot'; m.press('left'); assert m.at == 'line'
    m = Menu(); m.press('tab_right', 'tab_right', 'down', 'down', 'accept', 'accept', 'down'); s = m.picked(); s.set('areas', 24.0); s.get('cat').set('id', 'animal'); m.wide.get('loc').set('s', None); m.tick(); m.press(); t = m.texts(); assert '24 locations' in t and 'Location 1' in t and 'Location 24' not in t, t
    m.press('right', 'up'); t = m.texts(); m.inside(); assert 'Location 24' in t and 'Location 1' not in t, t   # it scrolls along
    m.press('accept'); assert ('area', s.get('id'), 2300.0) in m.log and m.target is s and s.get('x') == 2300.0; m.press('back', 'down'); assert m.wide.get('loc').get('on') is False and m.picked() is not s
def leads(m):   # as in the menu file: to an entry in its own list, and back to where it was
    def show_in(page, line, cat, view, x):
        m.page = vals(m.pages).index(page) + 1; m.line = vals(page.get('lines')).index(line) + 1; m.filter = int(view); m.open(cat, line); k = next((n for n, o in enumerate(vals(m.list), 1) if o is x), None)
        if k is None: return False
        m.spot = k; m.wide.get('to_entry')(); return True
    def show_entry(x):
        p = m.pages.get(4); l = next(l for l in vals(p.get('lines')) if l.get('cat') == x.get('cat').get('id')); got = bool(m.found.get(x.get('id')))
        return show_in(p, l, x.get('cat'), 3 if got and m.filter == 1 else 1 if not got and m.filter == 2 else m.filter, x)
    def view(to=None): m.filter = int(to or m.filter); return m.filter
    m.hosted.d.update(show_in=show_in, show_entry=show_entry, view=view, tried=lambda: None); return m
def test_goes_there():   # Needed to complete: Right goes into it, Enter to the entry of a row, Back returns to the same row
    for got in (False, True):
        m = leads(Menu()); to = m.lists.get('gym').get('spots').get(3); got and m.found.set(to.get('id'), True); m.hosted.set('goes', lambda s: T([False, to] + [False] * 8))
        jobs(m, 'gang', 'Gang Operations', {}, 2); s = m.picked(); at = (m.page, m.line, m.spot); t = m.texts(); m.inside(); assert 'NEEDED TO COMPLETE' in t and 'Go to entry' not in t, t
        m.press('right'); R = m.wide.get('ref'); assert R.get('on') is True and 'Back to entries' in m.texts(), m.texts(); m.inside(); m.press('accept'); assert m.picked() is s   # the first one leads nowhere
        m.press('down'); assert R.get('at') == 2 and 'Go to entry' in m.texts(); m.inside(); m.press('accept'); t = ' '.join(m.texts()); m.inside(); assert m.picked() is to and m.cat is to.get('cat') and 'Back to' in t and s.get('name').split()[0] in t and m.filter == (3 if got else 1), t
        m.press('down', 'up'); assert m.picked() is to; m.press('back'); assert m.picked() is s and (m.page, m.line, m.spot) == at and R.get('on') is True and R.get('at') == 2 and m.filter == 1 and m.wide.get('back') is None; m.inside()
        m.press('left'); assert R.get('on') is False and m.at == 'spot'; m.press('left'); assert m.at == 'line'
    m = leads(Menu()); to = m.lists.get('gym').get('spots').get(3); m.hosted.set('goes', lambda s: T([to])); jobs(m, 'gang', 'Gang Operations', {}, 2); s = m.picked(); m.press('right', 'right'); assert m.wide.get('back') is not None and m.picked() is to   # right opens it too, and left leads back
    m.press('left'); assert m.picked() is s and m.wide.get('back') is None; m.press('accept'); assert m.picked() is to
    m.press('down', 'left', 'down'); assert m.wide.get('back') is None and 'Back to' not in ' '.join(m.texts())   # another subcategory: forgotten
    m = leads(Menu()); m.hosted.set('goes', lambda s: T([False, False])); jobs(m, 'gang', 'Gang Operations', {}, 2); m.press('right'); assert not m.wide.get('ref').get('on')   # nothing to go to
def test_animals_there():   # a hunting area: who lives there, once the looking is done, and Enter goes to one
    m = leads(Menu()); gym = m.lists.get('gym'); all_ = vals(gym.get('spots')); n = [0]; m.press('tab_right', 'tab_right', 'down', 'down', 'accept', 'accept', 'down'); m.cat.set('id', 'hunting')
    def lives(s, job): n[0] += 1; [job.get('out').set(i + 1, x) for i, x in enumerate(all_)] if n[0] == 3 else None; return n[0] >= 3
    m.hosted.set('lives', lives); m.wide.get('ref').set('s', None); [m.tick() for _ in range(4)]; m.press(); t = m.texts(); m.inside(); assert n[0] == 3 and any('ANIMALS' in x for x in t), t
    m.press('right'); assert m.wide.get('ref').get('on') is True and 'Go to entry' in m.texts(), m.texts(); m.press('down', 'accept'); assert m.picked() is all_[1]; m.inside()
def test_stop_first():   # the brake only tapped on the move: why nothing happens
    m = leads(Menu()); m.device = 'pad'; m.rolling = True; m.press('tab_right', 'tab_right', 'down', 'down', 'accept', 'accept', 'down'); assert 'Stop the vehicle first.' not in m.texts()
    once = [T(['map'])]; m.hosted.set('tried', lambda: once.pop() if once else None); m.tick(); m.frame(); assert 'Stop the vehicle first.' in m.texts(), m.texts(); m.inside()
def test_fixed_places():   # nothing moves from entry to entry: the pictures, the names and the ratings stand at the same place, with a value or without
    def at(m, *w): m.frame(); return tuple(next((round(a[1], 1) for n, a in m.ops if n == 'draw_text_px' and a[2] == x and a[0] > m.size[0] * .6), None) for x in w)
    for cat, ids, words in (('vehicle', ('m-gauntlet5', 'm-airboat'), ('DESCRIPTION', 'BASE MODEL STATS', 'Speed', 'Strength', 'STREET')), ('weapon', ('g-smg_micro_default', 'g-melee_knife_diver'), ('DESCRIPTION', 'WEAPON STATS', 'Damage', 'Range'))):
        m = Menu(vehicle_sets=False); m.press('tab_right', 'tab_right', *['down'] * 4, 'accept'); m.cat.set('id', cat); m.set.set(cat + '_sets', False); m.folds.get('off').set(cat, True); m.tick(); m.press(); seen = set()
        for i in ids: m.picked().set('id', i); m.press('down', 'up'); seen.add(at(m, *words))
        assert len(seen) == 1 and None not in next(iter(seen)), seen; t = m.texts(); assert 'No ratings in the game' in t and t.count('-') >= 4 and ('No picture in the game' in t) == (cat == 'vehicle'), t
def test_code_tile():   # a safe: Hidden until asked for, then all of them on two lines, in a box that is always as high
    m = Menu(); m.press('tab_right', 'tab_right', 'down', 'down', 'accept', 'accept', 'down'); s = m.picked(); s.set('id', 'safe-x'); s.get('cat').set('id', 'safe'); s.set('code', '4519, 9142, 6267, 8140, 2892, 7244, 5228, 1747'); m.tick(); m.press(); t = m.texts(); assert 'CODE' in t and 'Hidden' in t and not any('4519' in x for x in t), t
    m.press('code'); t = m.texts(); m.inside(); assert 'Hidden' not in t and '1747' in ' '.join(t) and any(x.startswith('4519, ') for x in t) and not any(x.endswith('...') and '4519' in x for x in t), t
def test_parts_are_ticked_together():
    m = Menu(); m.press('tab_right', 'tab_right', 'down', 'down', 'down', 'accept'); assert m.list.n() == 2, m.list.n()
    i = next(k for k in (1, 2) if 'Sniper' in m.list.get(k).get('name')); [m.press('down') for _ in range(i - 1)]; m.press('alt', 'accept'); assert sum(1 for k in m.found.d if k.startswith('playlist')) == 4 and m.list.n() == 1
def test_spoilers():
    real = [x.get('real') for c in ('mission', 'task') for x in vals(Menu().lists.get(c).get('spots')) if ' ' in x.get('real')]
    m = Menu(); m.press('tab_right', 'tab_right'); m.press('show', 'show'); seen = set(m.texts())
    m.press('show', 'accept'); hid = m.picked(); assert hid.get('nth') == 48 and 'Reveal this one' in m.texts(); leaks = [t for t in m.texts() if any(r in t for r in real)]; assert not leaks, leaks
    m.press('reveal'); assert 'Press again to reveal' in m.texts() and hid.get('real') not in ' '.join(m.texts()); m.press('down', 'up', 'reveal'); assert hid.get('real') not in ' '.join(m.texts())
    m.press('reveal'); assert hid.get('real') in ' '.join(m.texts()); m.press('reveal'); assert hid.get('real') not in ' '.join(m.texts())
def test_code_and_notes():
    m = Menu(); m.press('tab_right', 'tab_right', *['down'] * 6, 'accept'); assert 'Show the code' in m.texts() and '4827' not in ' '.join(m.texts()); m.press('code'); assert 'Code: 4827' in m.texts(); m.press('down'); assert 'itself' not in ' '.join(m.texts()); m.press('back'); m.frame(); assert 'How it ticks.' in ' '.join(m.texts())
STANDOUTS = set(re.findall(r'(?m)^\{ "(k-[^"]+)"', (HERE.parent / 'scripts/lib/leonidacollectibles_lists.luau').read_text(encoding='utf-8').split('id = "standout"')[1].split('\n{ id = ')[0]))
def test_stats():
    m = Menu(); m.press('tab_right', 'tab_right', *['down'] * 4, 'accept', 'accept', 'down'); s = vals(load('leonidacollectibles_stats').get(m.picked().get('id'))); t = m.texts(); assert 'BASE MODEL STATS' in t and f'{s[0] / 10:.1f}' in t and str(int(s[5])) in t and str(int(s[6])) in t
def test_standouts_say_tbd():   # its own numbers, TBD where one is not proven, never those of the base model
    m = Menu(vehicle_sets=False); m.press('tab_right', 'tab_right', *['down'] * 4, 'accept'); m.cat.set('id', 'standout'); m.set.set('standout_sets', False); m.folds.get('off').set('standout', True); m.tick(); m.press(); t = m.texts(); assert 'BASE MODEL STATS' not in t and 'STANDOUT STATS' in t, t
    R = RATINGS[-1]; say = lambda i: (m.picked().set('id', i), m.press('down', 'up'), m.texts())[2]; rows = re.findall(r'(?m)^(\S+) ([-0-9a-f]{10}(?:[0-9a-f]{6})?)$', (HERE.parent / 'scripts/lib/leonidacollectibles_ratings.luau').read_text(encoding='utf-8')); cars = [r for r in rows if R.get('car')(r[0]) and not r[0].startswith('g-') and (r[0].startswith('s-') or r[0] in STANDOUTS)]
    for want in sorted({r[1].count('--') for r in cars}): i, c = next(r for r in cars if r[1].count('--') == want); t = say(i); assert ([x for x in t if x == '-'].__len__() == want + (0 if len(c) == 16 else 2)) and all(f'{int(c[k:k + 2], 16) / 10:.1f}' in t for k in range(0, 10, 2) if c[k] != '-') and 'STREET' in t and all(str(int(c[k:k + 3], 16)) in t for k in (10, 13) if len(c) == 16), (i, c, t)
    R.set('car', lambda i: T([54.0, 128.0 + 61, False, 30.0, 40.0])); t = say('k-37446ba'); assert '5.4' in t and '~6.1' in t and t.count('-') == 3, t   # the third way: only calculated
    R.set('car', lambda i: None)
    m.picked().set('id', 'k-ff57b260'); m.press('down', 'up'); t = m.texts(); assert 'No ratings in the game' in t and t.count('-') == 7, t
def test_gun_stats():   # a weapon has four, a variant also says how it differs from its gun; without ratings no block
    m = Menu(vehicle_sets=False); m.press('tab_right', 'tab_right', *['down'] * 4, 'accept'); m.set.set('variant_sets', False); m.folds.get('off').set('variant', True); m.cat.set('id', 'variant'); m.tick(); m.press(); m.host['lists'].set('weapon', T(id='weapon', name='Weapons', spots=T([T(id='g-pistol_civilian_default', name='Scorpio Nipper .38')])))
    say = lambda i: (m.picked().set('id', i), m.press('down', 'up'), m.texts())[2]; t = say('k-b1ac303b'); assert 'WEAPON STATS' in t and [x for x in t if x in ('Damage', 'Accuracy', 'Handling', 'Range')] == ['Damage', 'Accuracy', 'Handling', 'Range'] and {'2.8', '3.5', '8.7', '2.7', '−0.3'} <= set(t) and {'Compared with its base weapon, the Scorpio Nipper .38:', 'higher', 'lower'} <= set(t), t
    t = say('k-9ba43839'); assert '3.2' in t and '-' not in t, t; t = say('k-65761b58'); assert 'WEAPON STATS' in t and 'No ratings in the game' in t and t.count('-') == 4, t
    m.only.update({('k-b1ac303b', 'parts'): 'Engine: better', ('k-b1ac303b', 'looks'): ['Only for the looks: finish', 'finish', True], ('k-b1ac303b', 'keep'): T([T(['!', "Don't replace", 'Engine.', 'No shop sells this for this car.'])])}); t = say('k-b1ac303b'); j = ' '.join(t); assert "Don't replace" not in j and -1 < j.find("Can't be modified") < j.find('Only for the looks:') < j.find('finish') < j.find('Not sold in any shop.') and 'the look is gone' not in j and 'Only for the looks: finish' not in t, t   # no weapon variant can be changed
    m.cat.set('id', 'weapon'); t = say('g-pistol_civilian_default'); assert 'WEAPON STATS' in t and not any('Compared' in x for x in t), t; t = say('g-special_stungun_default'); assert '-' not in t and {'1.5', '9.0', '9.3', '3.5'} <= set(t), t
def test_looks_fit():   # the longest ones, in Russian: the note about the looks is never left out
    from test_hover import World
    H = World().h; ru = TEXTS.language('ru'); L = lambda x: ru.get(x, x); m = Menu(vehicle_sets=False, lang=L); m.press('tab_right', 'tab_right', *['down'] * 4, 'accept'); m.set.set('standout_sets', False); m.folds.get('off').set('standout', True); m.cat.set('id', 'standout')
    m.host['unique'] = lambda i, L, what=None: H.get('unique')(i, L, what); m.wide.get('use')(D(m.host)); m.tick(); m.press()
    for i in ('s-bourbon-windsor', 'k-b18f7182'): m.picked().set('id', i); m.press('down', 'up'); assert L('Only for the looks') + ':' in m.texts(), i; m.inside()
def test_map_sign():   # behind the count in a column of its own, never green; the outer edge is the first of all
    m = Menu(); m.host['mapped'] = lambda i: {'flamingo': True, 'card': 'some'}.get(i, False); m.wide.get('use')(D(m.host)); m.press('tab_right', 'tab_right'); m.inside(); C = m.wide.get('model').get('C')
    assert [n for n, a in m.ops[:2]] == ['draw_rect'] * 2 and abs(m.ops[0][1][2] - m.ops[1][1][2] - 6) < .1 and abs(m.ops[0][1][0] - m.ops[1][1][0] + 3) < .1
    counts = {round(a[0], 1) for n, a in m.ops if n == 'draw_text_px' and re.fullmatch(r'\d+/\d+', a[2]) and a[9] == 2}; assert len(counts) <= 3, counts
def test_category_icon():   # the same on the map or not: only the sign says it, also in the first column
    def look(on):
        m = Menu(); m.host['mapped'] = lambda i: on; m.host['page_mapped'] = lambda p: on; m.wide.get('use')(D(m.host)); m.press('tab_right', 'tab_right'); [m.tick() for _ in range(12)]; m.frame(); m.inside(); return m
    a, b, c = look(True), look(False), look('some'); name = lambda m: [(n, [round(v, 3) if isinstance(v, float) else v for v in x]) for n, x in m.ops]
    x, y, z = name(a), name(b), name(c); assert len(x) == len(y) == len(z) and [i for i in range(len(x)) if x[i] != y[i]], len(x); assert all(x[i][0] == y[i][0] == z[i][0] == 'draw_image' for i in range(len(x)) if x[i] != y[i] or x[i] != z[i]), [(x[i], y[i]) for i in range(len(x)) if x[i] != y[i]][:3]
    clip = lambda i: next(v for n, v in reversed(x[:i]) if n == 'push_clip_rect'); marks = [clip(i) for i in range(len(x)) if x[i] != y[i]]; assert all(m[2] < 26 for m in marks) and len({round(m[0]) for m in marks}) >= 2 and sum(m[0] < 480 for m in marks) >= 3, marks
def test_logo_and_icons():   # the logo has room in its column at each size and in each theme; the icons of both columns are in the middle of their rows, with a bar and without
    for th in ('vice', 'tide', 'dusk', 'paper', 'night', 'ember'):
        for size, scale in (((1920, 1080), 100), ((1280, 720), 70), ((3440, 1440), 150)):
            m = Menu(theme_name=th, w=size[0], h=size[1], scale=scale); m.press('tab_right', 'tab_right'); m.frame(); k = m.ops; P = lambda s: next(a for n, a in k if n == 'draw_text_px' and a[2] == s); a, b, c = P('LEONIDA'), P('COLLECTIBLES'), P('Crime')
            assert a[0] < b[0] and abs(a[1] - b[1]) < .01 and a[3] == b[3], (a, b); z = a[3] / 18; assert z > 0 and FONTS[2].of('COLLECTIBLES', b[3]) + b[0] < P('What Next')[0] + 220 * z + 40, (th, size, b)
    m = Menu(); m.press('tab_right', 'tab_right', 'down', 'down', 'down'); m.frame(); icons = [(a[0], a[1] + a[3] / 2) for n, a in m.ops if n == 'push_clip_rect' and abs(a[2] - a[3]) < .01 and 19 < a[2] < 22]; seen = set()
    for n, a in m.ops:   # the rows with a highlight, one in each column
        if n.startswith('draw_rect') and a[2] > 200 and 32 <= a[3] <= 44:
            for x, y in icons:
                if 0 < x - a[0] < 40 and a[1] < y < a[1] + a[3]: assert abs(a[1] + a[3] / 2 - y) < .6, (a, x, y); seen.add(x)
    assert len(seen) == 2, (seen, icons)
    y = next(a[1] + a[3] / 2 for n, a in m.ops if n == 'draw_text_px' and a[2] == 'Settings'); last = max(b for a, b in icons if a == min(x for x, _ in icons)); assert abs(last - y) < 4, (last, y)   # one without a bar
def test_timeline():   # the steps, their entries and the route
    from test_missables import World
    w = World(); w.until('Building a Life'); w.play('Building a Life'); w.play('Day Release'); m = Menu(); mm = w.m; [m.host['missed'].set(k, mm.get(k)) for k in ('about', 'way', 'now', 'late', 'text', 'notes', 'steps')]
    m.wide.get('use')(D(m.host)); soon = mm.get('soon'); m.lists.set('x-soon', soon); go = {'x-clockin': True, 'x-clockout': True}; build = m.build
    def fill(): mm.get('rows')(soon, 1, m.list); m.spot = max(2, m.spot)
    m.build = fill; m.host['build'] = fill; m.wide.get('use')(D(m.host)); [s.set('dist', 0.0) for s in vals(mm.get('spots'))]
    m.press('tab_right', 'tab_right'); line = m.pages.get(m.page).get('lines').get(1); line.set('cat', 'x-soon'); m.open(soon, line); m.spot = 2; m.press(); m.tick(); m.press(); t = m.texts(); assert 'Do it now: the clock is running' in t and 'Clock Out' in t and 'Time limit' in t and 'open now' in t and 'Clock In' == m.picked().get('name'), t; m.inside(); e = [x for x in vals(m.wide.get('model').get('entries')) if not x.get('head')]; assert e and all(x.get('x') >= 34 for x in e)
    if OUT: m.page_html('timeline')
    m.press('accept'); assert ('route', 'x-clockin') in m.log or m.target is None
    n = m.list.n(); [m.press('down') for _ in range(n)]; m.inside(); m.press('show'); assert m.filter == 1
def test_game_buttons():   # the game's own pictures when VISE has them, only with Xbox names
    m = Menu(); m.device = 'pad'; m.press('tab_right', 'tab_right'); assert 'LB' in m.texts(); drawn = []
    m.vise.get('ui').set('draw_game_atlas', lambda *a: drawn.append(a) or True); m.vise.set('gameui', T(game_atlas=lambda: T(width=1000.0, height=500.0, icons=T(**{f'btn_{n}': T([10.0, 20.0, 60.0, w]) for n, w in dict(a=60.0, b=60.0, x=60.0, y=60.0, lb=36.0, rb=36.0, lt=50.0, view=60.0, dpad=60.0).items()}))))
    m.vise.set('log', lambda t: None); m.frame(); [m.wide.get('tick')(0.6) for _ in range(3)]; m.tick(); m.press(); assert drawn and 'LB' not in m.texts() and all(0 <= v <= 1 for a in drawn for v in a[4:8]), drawn; m.inside(); drawn.clear(); m.ps = True; m.tick(); m.press(); assert not drawn and 'L1' in m.texts()
def test_buttons_differ():   # every button has a picture of its own: our drawings, also when VISE cannot draw its sheet, and the game's
    XBOX, PS = ['A', 'B', 'X', 'Y', 'LB', 'RB', 'LT', 'RT', 'LS', 'RS', 'View', 'Menu', 'D-pad', 'Up', 'Down', 'Left', 'Right'], ['×', 'O', 'Square', 'Triangle', 'L1', 'R1', 'L2', 'R2', 'L3', 'R3', 'Share', 'D-pad', 'Up', 'Down', 'Left', 'Right']
    rects = {n: [10.0 + i * 60, 20.0, 40.0, 40.0] for i, n in enumerate(['a', 'b', 'x', 'y', 'lb', 'rb', 'lt', 'rt', 'l3', 'r3', 'view', 'menu', 'dpad', 'dpad_up', 'dpad_down', 'dpad_left', 'dpad_right'])}
    for names, ps, how in ((XBOX, False, None), (XBOX, False, False), (XBOX, False, True), (PS, True, True)):
        m = Menu(); m.device, m.ps = 'pad', ps; m.vise.set('log', lambda t: None); order, on = [], [how]
        if how is not None:
            m.vise.get('ui').set('draw_game_atlas', lambda *a: (order.append('draw'), m.ops.append(('game', a)) if a[11] else None, on[0])[2]); m.vise.set('gameui', T(game_atlas=lambda: (order.append('ask'), T(width=2048.0, height=1024.0, icons=T(**{'btn_' + n: T(r) for n, r in rects.items()})))[1]))
        m.wide = load('leonidacollectibles_wide', vise=m.vise); m.wide.get('use')(D(m.host)); [m.wide.get('tick')(1.1) for _ in range(3)]; assert not order, 'asked for before the layer is up'
        m.wide.get('frame')(); m.wide.get('tick')(1.1); m.wide.get('frame')(); m.ops = []; seen = {}
        def look(n): m.ops = []; w = one(m.wide.get('button')(n, 100.0, 100.0, 34.0, 1.0)); return w, repr([(o, [x for x in a if not callable(x)]) for o, a in m.ops if o != 'game' or on[0]])
        for n in names:
            w, o = look(n); assert o not in seen, (n, 'looks like', seen[o]); seen[o] = n; assert (how is True and not ps) == any(q[0] == 'game' for q in m.ops), n
            if how is True and not ps: a = next(a for q, a in m.ops if q == 'game'); want = 'btn_' + {'LS': 'l3', 'RS': 'r3', 'D-pad': 'dpad', 'Up': 'dpad_up', 'Down': 'dpad_down', 'Left': 'dpad_left', 'Right': 'dpad_right'}.get(n, n.lower()); assert abs(a[4] * 2048 - rects[want[4:]][0]) < 0.01, n
        if how is True and not ps:   # it stops working in the middle: still the right buttons
            on[0] = False; again = {}; [again.setdefault(look(n)[1], n) for n in names]; assert len(again) == len(names)
def test_hints_stay():   # the keys at the bottom, the filter and the counts do not come and go while running through the lists
    for device in ('pad', 'key'):
        m = Menu(); m.device = device; m.press('tab_right', 'tab_right'); lines = m.pages.get(m.page).get('lines').n(); keys = lambda q: tuple(h.get('text') for h in vals(q.get('left')) + vals(q.get('right'))); seen = {}; opened = 0
        for frames in (8, 1, 3, 1, 9, 2):
            for way in ['down'] * lines:
                m.pressed.set(way, True); m.held.set(way, 0); m.tick(); m.pressed.d.clear(); m.held.d.clear()
                for f in range(frames + 1):
                    if f: m.tick()
                    q = m.wide.get('model'); opened += m.cat is None; now = (keys(q), q.get('filter'), q.get('filters') is None, q.get('switch') is None, q.get('cars') is None, q.get('counts') is None); assert seen.setdefault(m.line, now) == now, (m.line, seen[m.line], now)
        assert opened > 5, 'never between two lists'
def test_near():
    q = lambda i, x, **k: T(id=i, x=float(x), y=0.0, name=i, **k); found = T(); a, b, c = T(id='a', spots=T([q('a1', 10), q('a2', 900), q('a3', 20, nowhere=True)])), T(id='b', spots=T([q('b1', 100), q('b2', 5)])), T(id='c', spots=T([q('c1', 0, areas=T([600.0, 0.0, 0.0, 400.0]))]))
    [x.set('cat', q_) for q_ in (a, b, c) for x in vals(q_.get('spots'))]
    asked, whole, end = [], [], []; n = load('leonidacollectibles_near'); here = [0.0, 0.0]; n.get('use')(T(lists=T([a, b, c]), all=T([a, b, c]), found=found, at=lambda: here, spots=lambda cat, s: asked.append((cat.get('id'), [x.get('id') for x in vals(s)])), list=lambda cat: whole.append(cat.get('id')), done=lambda: end.append(1)))
    [n.get('tick')() for _ in range(4)]; asked.clear(); whole.clear(); n.get('tick')(); assert asked == [('a', ['a1']), ('b', ['b1', 'b2']), ('c', ['c1'])], asked
    found.set('b2', True); asked.clear(); n.get('tick')(); assert ('b', ['b1']) in asked and len(whole) == 1; [n.get('tick')() for _ in range(6)]; assert set(whole) == {'a', 'b', 'c'}   # a whole list each second
    here[0] = 5000.0; [n.get('tick')() for _ in range(4)]; asked.clear(); n.get('tick')(); assert not asked
    o = lambda: [x.get('spot').get('id') for x in vals(one(n.get('others')(a.get('spots').get(1), 3)))]; assert o() == ['b1']; found.set('b1', True); assert o() == []; found.d.clear(); assert o() == ['b2', 'b1']; n.get('use')(T(all=T([a, b, c]), found=found, shown=lambda q_: q_.get('id') != 'b')); assert o() == []   # not on the map
def test_near_is_shown():
    m = Menu(); m.press('tab_right', 'tab_right', 'down', 'down', 'accept', 'accept', 'down'); assert 'ALSO NEARBY' not in m.texts()   # only with its setting
    m = Menu(also=True); m.press('tab_right', 'tab_right', 'down', 'down', 'accept', 'accept', 'down'); t = m.texts(); assert 'ALSO NEARBY' in t, t; one_ = t[t.index('ALSO NEARBY') + 2]; o = next(x for c in vals_of(m.lists) for x in vals(c.get('spots')) if one(m.linked.get('title')(x.get('name'))) == one_ and not m.found.get(x.get('id')))
    m.found.set(o.get('id'), True); m.linked.get('spread')(m.found); m.tick(); m.press(); t = m.texts(); assert one_ not in t[t.index('ALSO NEARBY'):], one_
def test_vehicles():   # to look things up: categories, orders, the panel, the game's own text
    m = Menu(teleport=True, vehicle_sets=False); to = ['tab_right', 'tab_right', *['down'] * 4]; m.press(*to, 'accept'); names = lambda: [x.get('name') for x in vals(m.list)]; text = lambda: ' | '.join(m.texts()); kind = lambda x: one(m.cars.get('kind_name')(x))
    assert m.list.n() == 282 and names() == sorted(names()) and 'Show: All' in m.texts() and 'Sort: Name' in m.texts() and 'Back' in m.texts()
    for gone in ('Set route', 'Nearest', 'Show on map', 'Teleport', 'Tour'): assert gone not in m.texts(), gone
    assert kind(m.picked()) in text(); n = len(m.log); m.press('extra', 'map', 'accept', 'teleport'); assert m.log[n:] == [] and m.target is None and not m.shades
    m.press('down', 'sets'); was = m.picked(); assert 'By type' in m.texts() and 'Sort by' in m.texts() and 'Close without a change' in m.texts() and 'Asphalt Handling' in m.texts()
    m.press('show', 'alt', 'extra'); assert m.asking is None and m.which() == 3; m.press('back'); assert 'Sort by' not in m.texts() and m.at == 'spot' and m.picked() is was
    m.press('sets', 'left', 'accept'); s = m.picked(); fold = [x for x in vals(m.list) if x.get('fold')]; assert m.set.get('vehicle_sets') is not False and len(fold) == 19 and s is was and 'Show: By type' in m.texts() and [x.get('name') for x in fold] == vals(load('leonidacollectibles_kinds').get('names')), (s.get('name'), was.get('name'), [x.get('name') for x in fold], [x for x in m.texts() if 'Show' in x])
    g = one(m.folds.get('head')(s)); assert g.get('open') and [kind(x) for x in vals(m.list) if not x.get('fold')] == [g.get('name')] * g.get('all') and sum(x.get('all') for x in fold) == 282; n = len(m.log)
    while not m.picked().get('fold'): m.press('up')
    m.press('extra', 'map', 'alt'); assert m.log[n:] == [] and m.asking is None and 'Close group' in m.texts() and 'Mark as collected' not in m.texts(); m.press('accept'); assert m.list.n() == 19; m.press('sets', 'right', 'accept'); assert m.list.n() == 282
    s = m.picked(); m.press('sets'); [m.press('down') for _ in range(7)]; p = m.cars.get('panel'); assert p.get('part') == 2, (p.get('part'), p.get('i')); [m.press('up') for _ in range(9)]; assert p.get('part') == 1 and p.get('i') <= 3
    while p.get('part') == 1: m.press('down')
    while (p.get('i') - 1) % 3: m.press('left')
    m.press('right', 'right', 'accept'); st = load('leonidacollectibles_stats'); v = [st.get(x.get('id')).get(1) if st.get(x.get('id')) else -1 for x in vals(m.list)]; assert v == sorted(v, reverse=True) and m.picked() is s and 'Sort: Speed' in m.texts(), v
    assert f'Speed {st.get(m.picked().get("id")).get(1) / 10:.1f}' in m.texts()
    def pick(part, i): m.press('sets'); q = m.cars.get('panel'); q.set('part', part); q.set('i', i); m.press('accept')
    pick(2, 3); v = [st.get(x.get('id')).get(1) if st.get(x.get('id')) else 1e9 for x in vals(m.list)]; assert v == sorted(v) and m.set.get('car_up') is True   # the other way around
    pick(1, 2); assert m.list.n() == 282 and st.get(m.list.get(282).get('id')) is None and st.get(m.list.get(1).get('id')); pick(2, 9); assert st.get(m.list.get(282).get('id')) is None and m.set.get('car_up') is False and one(m.cars.get('value')(m.list.get(282))) == 'No stats' and one(m.cars.get('value')(m.list.get(1))).startswith('Street ')
    pick(2, 1); ids = [x.get('id') for x in vals(m.list)]; m.press('show'); assert m.which() == 1 and m.list.n() == 71 and m.filter == 1; m.press('show', 'show')
    m.build(); m.spot = next(i for i, x in enumerate(vals(m.list), 1) if x.get('id') == 'm-vitello'); m.tick(); m.press(); assert 'High-end supercar.' in m.texts() and [t for t in m.texts() if t.startswith('Supercars')]; m.set.set('lang', 'de'); m.tick(); m.press(); assert 'Supersportwagen.' in m.texts(); m.set.set('lang', 'es'); m.tick(); m.press(); assert 'High-end supercar.' in m.texts()
    m.press('sets', 'tab_right'); assert m.cars.get('panel') is None; m.press('tab_left'); m.line = 5; m.press('sets'); assert m.at == 'spot' and 'Sort by' in m.texts()
    for bad in (T(car_order='x', car_filter=0.5), T(car_order=0), None): q = T(); m.cars.get('load')(bad, q); assert (q.get('car_order'), q.get('car_up'), q.get('car_filter')) == (1, True, 3)
    m = Menu(); m.device = 'pad'; m.press(*to, 'accept'); m.pressed.set('sets', True); m.held.set('sets', 0); m.tick(); m.pressed.d.clear(); m.pressed.set('down', True); m.held.set('down', 0); m.tick(); m.pressed.d.clear(); m.held.d.clear(); m.tick(); assert m.cars.get('panel') is None   # RS + D-pad is the menu's shortcut
def test_groups():   # the long lists by type, in the order of the table
    m = Menu(); m.press('tab_right', 'tab_right', 'down', 'down', 'accept'); f = vals(m.list); assert [x.get('name') for x in f] == ['B&G', 'Crowex', 'Novak'] and all(x.get('fold') for x in f), [x.get('name') for x in f]
    c = m.texts(); assert 'Open group' in c and 'All' in c and 'B&G' in c; m.press('extra'); s = m.picked(); assert not s.get('fold') and s is m.target and one(m.folds.get('head')(s)).get('open')   # the closest one opens its group
    m.press('sets'); assert m.set.get('watch_sets') is False and m.picked() is s and m.set.get('vehicle_sets') is not False; m.press('sets'); assert m.picked() is s
    of = m.folds.get('kind'); g = load('leonidacollectibles_groups'); names = {'standout': 19, 'weapon': 12, 'variant': 12, 'animal': 7}
    for row in (LIB.parent.parent / 'tools/groups.tsv').read_text(encoding='utf-8').splitlines():
        if row and row[0] != '#': q = row.split('\t'); assert one(of(T(id=q[1], name=q[2], cat=T(id=q[0], spots=T())))) == q[3], q
    assert all(g.get(k).get('names').n() == n for k, n in names.items())
def at_search(pad=False):
    m = Menu(); m.device = 'pad' if pad else 'keyboard'; m.press('tab_right', 'tab_right', 'left'); m.press(*['up'] * 3); assert m.find.t.get('here') and m.wide.get('focus') == 'cats'; return m
def test_search():   # no other page and no click: the field is there as soon as the search is picked, the matches follow each letter
    m = at_search(); t = m.texts(); assert 'A name, or part of it' in t and 'Type at least two letters.' in t and 'Q' not in t and 'Search' in t and 'Crime' in ' '.join(t); m.inside()
    q = m.find; q.type('wat'); m.frame(); t = m.texts(); assert 'Wat' in t and '9/39' not in t and 'Typing is experimental' in t and m.at == 'line' and all(not x.get('head') for x in vals(m.wide.get('model').get('entries'))) and not any(x.get('on') for x in vals(m.wide.get('model').get('entries'))); m.inside()   # no lists among them, none picked
    m.press('down'); q.settle(); assert m.at == 'spot' and m.cat is q.cat and not q.t.get('here'); m.press('down', 'up'); assert m.at == 'spot'; m.press('up'); assert q.t.get('here') and 'Wat' in m.texts() and not q.t.get('letters')   # down to the matches, up to the field
    q.type('c'); assert q.t.get('query') == 'Watc'; m.press('back'); m = at_search(); q = m.find; q.type('wat'); m.press('up'); assert not q.t.get('here') and m.page == 1 and m.at == 'line'; m.press('up'); assert q.t.get('here'); m.press('down'); assert not q.t.get('here') and m.page == 1; m.press('up')   # with something typed: back to the category that was open; only passing by: on to the next one
    m = at_search(); q = m.find; q.type('wat'); m.press('left'); assert not q.t.get('here') and m.at == 'line' and m.page == 1; m.press('up'); q.type('b'); assert q.t.get('query').lower() == 'b'; m.press('left', 'up')   # left: to the categories, and a new word begins anew
    q.type('3 hole'); m.frame(); t = m.texts(); assert q.t.get('query') == '3 hole' and '3 Hole Ski Mask (Black)' in t and '2 matches' in t, t; m.inside()   # typed over the old one, and only what fits
    q.keys.append('BACK'); q.settle(); assert q.t.get('query') == '3 hol'
    q.type('e'); q.done(); assert m.cat is q.cat and m.at == 'spot' and m.list.n() == 2 and not q.t.get('here'), (m.at, m.list.n())   # Enter: to the matches, the menu stays open
    assert m.open_; m.press('left'); assert q.t.get('here') and q.t.get('query') == '3 hole'; q.type('straw'); assert q.t.get('query') == 'straw' and vals(q.cat.get('spots'))[0].get('name') == 'Straw Hat'
    q.type('zzzz'); m.frame(); assert 'Nothing found.' in m.texts(); q.done(); assert m.at == 'line' and q.t.get('here') and m.open_   # nothing to go to
def test_search_ways_out():   # from the field one press is enough, always to the category that was open, whatever is typed, and every key works after it
    for pad in (False, True):
        for text in ('', 'w', 'wat', 'zzzz'):
            for way in ('left', 'back', 'mouse') + (('escape',) if not pad else ('letters left', 'letters back')):
                m = at_search(pad); q = m.find; text and q.type(text); m.device = 'pad' if pad else 'keyboard'; m.press(); what = (pad, text, way)
                if way.startswith('letters'): m.press('accept'); assert q.t.get('letters'), what; one(q.t.get('field')()).set('col', 1); way = way[8:]
                elif way == 'back' and not pad: continue   # the key deletes a letter there
                if way == 'escape': q.keys.append('ESCAPE'); q.down = {'ESCAPE'}; m.tick(); q.down = set(); q.settle()
                elif way == 'mouse': m.press('down' if text == 'zzzz' else 'left')
                else: m.press(way)
                m.frame(); assert m.open_ is not False and not q.t.get('here') and m.at == 'line' and m.page == 1 and m.wide.get('model').get('focus') == 'cats', what
                m.press('down'); assert m.page == 2, what; m.press('up', 'up'); assert q.t.get('here'), what
    m = at_search(); q = m.find; q.type('wat'); q.done(); assert m.at == 'spot'; m.press('left'); assert q.t.get('here'); m.press('left'); assert not q.t.get('here') and m.page == 1   # from the matches: one press to the field, one to the categories
def test_search_finds_collected():   # whatever the lists show; of equal matches the ones to find come first
    for view in (1, 2, 3):
        m = at_search(); m.filter = view; q = m.find; all_ = [x for x in vals(m.lists.get('watch').get('spots'))]; [m.found.set(x.get('id'), True) for x in all_[:3]]; name = all_[0].get('name'); q.type(name[:12]); got = vals(q.cat.get('spots')); assert all_[0] in got, name
        rank = [(q.cat.get('rank').get(x.get('id')), bool(m.found.get(x.get('id')))) for x in got]; assert rank == sorted(rank) and got[0] is not None, rank
def test_sort_button():   # Y sorts and sets no route; the button for Nearest does. What stands at the bottom is what it does
    for device in ('pad', 'keyboard'):
        m = Menu(watch_sets=False); m.press('tab_right', 'tab_right', 'down', 'down'); m.device = device; m.tick(); m.frame(); assert 'Sort: Closest' in m.texts() and 'Nearest' in m.texts(), m.texts()
        m.press('sort'); assert m.how == 'name' and m.target is None and m.at == 'line' and 'Sort: Name' in m.texts(), m.texts(); m.press('accept', 'down', 'sort'); assert m.how == 'near' and m.target is None and m.spot == 1 and 'Sorted by: Closest' in m.texts()
        m.press('extra'); m.tick(); assert m.target is not None and m.how == 'near', device
    m = at_search(); m.find.type('wat'); m.find.done(); m.frame(); assert m.at == 'spot' and not [x for x in m.texts() if x.startswith('Sort')]; m.press('sort'); assert m.target is None and m.how == 'near' and m.at == 'spot'   # matches stay in their order
def test_search_pad():
    m = at_search(True); q = m.find; assert 'Type' in m.texts() and 'Q' not in m.texts(); m.press('accept'); t = m.texts(); assert 'Q' in t and 'Search' in t and m.find.t.get('letters'); m.inside()
    m.press('accept', 'up', 'right', 'accept'); assert q.t.get('query').lower() == 'q2'; m.press('alt', 'alt'); assert q.t.get('query') == ''; m.press('back'); assert not q.t.get('letters') and not q.t.get('here') and m.open_ and 'Q' not in m.texts() and m.page == 1; m.press('up'); assert q.t.get('here')
    q.type('super'); m.device = 'pad'; m.press(); assert not any(x.startswith('Supercars, ') for x in m.texts())
    m.press('accept'); assert q.t.get('letters'); [m.press('down') for _ in range(6) if m.at == 'line']; q.settle(); assert m.at == 'spot' and m.cat is q.cat and not q.t.get('letters') and 'Q' not in m.texts(); m.press('up'); assert q.t.get('letters') and 'Q' in m.texts()   # below the letters are the matches, above the first one the letters
    m.press('up', 'up', 'up', 'up'); assert q.t.get('letters'); m.device = 'keyboard'; m.tick(); m.frame(); assert not q.t.get('letters') and 'Q' not in m.texts(); m.device = 'pad'
    m.press('back', 'left'); m = at_search(True); m.press('tab_right'); assert not m.find.t.get('here'); m = at_search(True); m.press('back'); assert m.open_ is not False and not m.find.t.get('here') and m.page == 1; m.press('back'); assert m.open_ is False   # to the categories first, and from there it closes
def test_words():   # numbers and short words only where a word begins
    f = lambda a, b: one(load_texts().get('fits')(a, b)) is True; assert f('3 hole ski mask', '3') and not f('jump 103', '3') and f('jump 103', '10') and f('golf rookie', 'rook') and f('golf rookie', 'ooki') and not f('golf rookie', 'oo')
def test_sets_fold():
    m = Menu(); to = ['tab_right', 'tab_right', *['down'] * 5, 'accept']; m.press(*to); heads = lambda: [x for x in vals(m.list) if x.get('fold')]; left = lambda x: x.get('all') - x.get('n'); text = lambda: ' '.join(m.texts())
    assert len(heads()) == m.list.n() == 17 and m.picked() is heads()[0], (len(heads()), m.list.n())   # all closed; the full set has nothing to find
    assert [left(x) for x in heads()] == sorted(left(x) for x in heads()) and 'Open set' in m.texts() and 'Mark as collected' not in m.texts() and 'Back' in m.texts()
    h = m.picked(); n, all_ = int(h.get('n')), int(h.get('all')); assert f'Card set, {n} of {all_} collected' in text() and f'{all_ - n} missing. The closest:' in text() and 'Find all cards of any 15 of the 18 sets for 100%.' in text() and 'pawn' not in text()
    m.press('alt'); assert m.asking is None   # nobody ticks a whole set
    m.press('accept'); assert m.list.n() == 17 + all_ - n and 'Close set' in m.texts(); m.press('down'); c = m.picked(); assert not c.get('fold') and 'Mark as collected' in m.texts() and 'Set: ' + h.get('name') in text()
    m.press('alt', 'accept'); assert h.get('n') == n + 1 and not m.picked().get('fold') and one(m.folds.get('head')(m.picked())) is h   # its count goes on, and the player stays in the set
    m.press('up'); [m.press('up') for _ in range(20) if not m.picked().get('fold')]; assert m.picked() is h; m.press('accept'); assert m.list.n() == 17 and m.at == 'spot'; m.press('right'); assert h.get('open'); m.press('accept'); assert not h.get('open')
    m.press('down', 'extra'); s = m.picked(); assert not s.get('fold') and s is m.target and one(m.folds.get('head')(s)).get('open')   # the closest one opens its set
    m.press('show', 'show'); assert len(heads()) == 18 and sum(x.get('all') for x in heads()) == 480 and heads()[-1].get('name') == 'Backyard Wrestling'
    while not m.picked().get('fold'): m.press('up')
    m.press('back'); assert m.at == 'line'; m.press('extra'); assert m.at == 'spot' and not m.picked().get('fold') and m.picked() is m.target
    m.press('accept', 'down', 'down'); c = m.picked(); assert 'All cards' in m.texts(); m.press('sets'); assert m.set.get('card_sets') is False and not heads() and m.picked() is c and 'By set' in m.texts() and one(m.folds.get('set')(c)) in text() and 'Back' in m.texts()
    m.press('sets'); assert m.picked() is c and one(m.folds.get('head')(c)).get('open') and m.at == 'spot'; m.press('back'); assert m.at == 'line'; m.press('sets'); assert not heads() and m.at == 'line'
    m = Menu(card_sets=False); m.press(*to); assert not heads() and m.list.n() == sum(1 for x in vals(m.lists.get('card').get('spots')) if not m.found.get(x.get('id'))) and 'Mark as collected' in m.texts()   # as one list
def test_waink_groups():
    m = Menu(); c = T(id='waink', name='WAiNK Locations', spots=T(), found=0); m.lists.set('waink', c); rows = re.findall(r'^\{ "(k\w+)",.*?"([^"]+)"', (LIB / 'leonidacollectibles_extra.luau').read_text(encoding='utf-8').split('id = "waink"')[1].split('\n} }')[0], re.M)
    for i, (sid, n) in enumerate(rows): c.get('spots').set(i + 1, T(id=sid, name=n, cat=c, note=m.linked.get('notes').get(sid) or '', dist=240.0 + i * 37, x=1.0, y=2.0, z=3.0, nowhere=False))
    by = {}; [by.setdefault(one(m.folds.get('set')(x)), []).append(x.get('id')) for x in vals(c.get('spots'))]
    assert {k: len(v) for k, v in by.items()} == {'Landmarks': 31, 'Curiosities': 35, 'Sculptures': 23, 'Peewees Billboards': 4, 'No Flusher Tags': 15}, by.keys()
    notes = m.linked.get('notes'); assert all('Snapmatic' in notes.get(i) for i in by['Peewees Billboards'])
    p, l = next((p, l) for p in vals(m.pages) for l in vals(p.get('lines')) if p.get('name') == 'Collectibles' and l.get('cat') == 'playlist'); l.set('cat', 'waink'); m.page = vals(m.pages).index(p) + 1; m.line = vals(p.get('lines')).index(l) + 1
    m.press('accept'); heads = [x for x in vals(m.list) if x.get('fold')]; assert len(heads) == 5, (m.at, m.list.n())
    text = lambda: ' '.join(m.texts()); assert 'Open group' in text() and 'By group' not in text() and 'Group, ' in text() and '100% needs any' not in text() and 'Open set' not in text()
    while m.picked().get('name') != 'Peewees Billboards': m.press('down')
    assert 'sponsored post on' in text() and 'Snapmatic' in text(); m.press('accept'); assert 'Close group' in text(); m.press('down'); assert not m.picked().get('fold') and 'Peewees Billboards' in text()
    m.press('sets'); assert 'By group' in text() and m.set.get('waink_sets') is False and m.set.get('card_sets') is not False and not [x for x in vals(m.list) if x.get('fold')]
def test_story_off():
    m = Menu(story=False); hide = m.missions.get('lines'); real = [x.get('real') for c in ('mission', 'task') for x in vals(m.lists.get(c).get('spots')) if ' ' in x.get('real') and x.get('real') not in ('Ocean Beach', 'Island Dreams')]; count = lambda: [vals(p.get('lines')) for p in vals(m.pages)]; before = count()
    m.pages.get(1).get('lines'); hide(m.pages); assert not [l for p in count() for l in p if l.get('cat') in ('mission', 'task')]
    todo = next(x.get('real') for x in vals(m.lists.get('mission').get('spots')) if not m.found.get(x.get('id')) and ' ' in x.get('real')); assert one(m.missions.get('mask')(f'After {todo}.')) == 'After (hidden mission).' and one(m.missions.get('name')(todo)) == '(hidden mission)'
    m.set.set('titles', True); assert one(m.missions.get('name')(todo)) == '(hidden mission)'   # off is off
    for _ in range(m.pages.n()): m.press('down', 'tab_right'); assert not [t for t in m.texts() if any(r in t for r in real) or 'Story mission' in t or 'Optional' in t or '/92' in t]
    m.set.set('titles', False); m.set.set('story', True); hide(m.pages); assert all([a is b for x, y in zip(count(), before) for a, b in zip(x, y)]) and [len(x) for x in count()] == [len(x) for x in before] and one(m.missions.get('name')(todo)).startswith('Story mission')
def test_everything_fits():
    n = 0
    for size in ((1920, 1080), (3840, 2160), (2560, 1080), (1280, 800)):
        m = Menu(w=size[0], h=size[1], teleport=True)
        for p in range(m.pages.n()):
            m.frame(); m.inside(); n += 1
            for _ in range(3 if size[0] > 1920 else 9): m.press('down'); m.inside(); n += 1
            m.press('accept'); m.inside(); m.press('down', 'down', 'down'); m.inside(); (m.at == 'spot' and m.press('back')); m.press('tab_right')
    print('     ', n, 'pictures of the menu checked')
def about_menu(lang=lambda x: x, added=True, **k):
    m = Menu(lang=lang, **k); m.press('tab_left'); i = m.page; assert m.pages.get(i).get('name') == 'Settings'; _ = next(i for i in range(1, m.pages.n() + 1) if m.pages.get(i).get('name') == 'Settings'); v = m.pages.get(i).get('lines')
    q = v.get(1); [q.set(k_, v_) for k_, v_ in dict(value='', hint='What the signs mean.', version='1.2.0', added=added).items()]; m.press('up', 'accept'); return m   # Help & About is the last group, the guide its first line
def test_signs():   # every sign with its text, none cut and none under the version, in every language, with the add-on and without
    src = (LIB / 'leonidacollectibles_wide.luau').read_text(encoding='utf-8'); part = src[src.index('local SIGNS'):src.index('function P.legend_draw')]; n = part.count('\n    { "'); assert n == 8
    for code in ('en', 'de', 'es', 'pt', 'ro'):
        words = {} if code == 'en' else TEXTS.language(code)
        for title, text in re.findall(r'"([^"]+)", "([^"]+)" \}', part): assert code == 'en' or title in words and text in words, (code, title, text)
        L = lambda t: words.get(t, t); m = about_menu(L); t = [a[2] for o, a in m.ops if o == 'draw_text_px']; at = {a[2]: a for o, a in m.ops if o == 'draw_text_px'}
        for title, _ in re.findall(r'"([^"]+)", "([^"]+)" \}', part): assert L(title) in t, (code, title)
        last = L('Collected already, or no longer possible.'); low = max(a[1] for x, a in at.items() if x and last.startswith(x.rstrip('.'))); foot = max(a[1] for o, a in m.ops if o == 'draw_text_px' and a[2] == 'LEONIDA'); assert low + 18 <= foot - 8, (code, low, foot)   # the logo next to the version
        assert L('Version %s') % '1.2.0' in t and not any('add-on' in x for x in t)
        n = about_menu(L, False); assert not any(o == 'draw_text_px' and a[2].endswith('...') and a[0] > 1200 for o, a in n.ops), code
    t = [a[2] for o, a in about_menu(added=None).ops if o == 'draw_text_px']; assert any(x.startswith('Looking for updates needs') for x in t)
def scale(size, german):   # 75, 100 and 125 %: the panel gets as large as asked for, in the middle, and nothing of any page is ever off the screen
    de = TEXTS.language('de'); n = 0
    for w, h in ((1920, 1080), (3840, 2160), (2560, 1080), (1280, 800), (1024, 768), (1080, 1920)):
        for lang in ((lambda x: de.get(x, x)) if german else (lambda x: x),):
            span = lambda m: max(a[0] + a[2] for op, a in m.ops if op == 'draw_rect') - min(a[0] for op, a in m.ops if op == 'draw_rect')
            if size != 100:   # the same way through the pages in the normal size
                m = Menu(w=w, h=h, scale=100, lang=lang, teleport=True)
                for p in range(m.pages.n()): m.press('back'); m.press('tab_right')
                full = span(m)
            m = Menu(w=w, h=h, scale=size, lang=lang, teleport=True)
            for p in range(m.pages.n()):
                for keys in ((), ('down',), ('accept',), ('down', 'down'), ('back',)):
                    m.press(*keys); clip = 0; n += 1; q = m.ops[0][1]
                    for op, a in m.ops:
                        clip += (op == 'push_clip_rect') - (op == 'pop_clip_rect')
                        if clip or op not in ('draw_rect', 'draw_text_px'): continue
                        ww = a[2] if op == 'draw_rect' else FONTS[int(a[8])].of(a[2], a[3]); x = a[0] - (0 if op == 'draw_rect' else ww * int(a[9]) / 2); hh = a[3]
                        assert x >= 0 and a[1] >= 0 and x + ww <= w and a[1] + hh <= h, (w, h, size, op, a)
                m.press('tab_right')
            wide = span(m)
            if size != 100: want = full * size / 100; assert wide <= w and (abs(wide - want) < 3 or size == 125 and wide < want), (w, h, size, wide, want)
    print('     ', n, 'pictures in', size)
def test_scale_100(): scale(100, False)
def test_scale_100_de(): scale(100, True)
def test_scale_75(): scale(75, False)
def test_scale_75_de(): scale(75, True)
def test_scale_125(): scale(125, False)
def test_scale_125_de(): scale(125, True)
def test_reset_question():
    m = Menu(); m.asking = T(on=True, name='What is marked as collected stays as it is.', title='Reset all settings?', verb='Reset'); m.tick(); m.frame(); t = m.texts(); assert 'Reset all settings?' in t and 'Reset' in t and 'What is marked as collected stays as it is.' in t and 'Mark as collected?' not in t; m.inside()
    m.asking = T(on=True, name='A'); m.tick(); m.frame(); assert 'Mark as collected?' in m.texts()
def test_two_counts():   # green for 100%, gold for everything, and once if they are the same
    m = Menu(); m.press('tab_right', 'tab_right'); C = {k: tuple(v / 255 for v in x) for k, x in (('green', (95, 211, 138)), ('gold', (255, 206, 84)))}
    ink = lambda t: [tuple(a[4:7]) for n, a in m.ops if n == 'draw_text_px' and a[2] == t]; t = m.texts(); near = lambda a, b: all(abs(x - y) < 1e-6 for x, y in zip(a, b))
    assert near(ink('336/480')[0], C['gold']) and near(ink('9/34')[0], C['gold']) and '4/15' not in t and '44%' in t and 'Needed for 100%' in t and 'Completionist' in t and 'Extras' not in t, t
    m.press(*['down'] * 5); assert '336 of 480 cards' not in m.texts() and 'For 100%: 4 of 15 sets' in m.texts()   # only what the row does not say
    m = Menu(complete=False); m.press('tab_right', 'tab_right'); t = m.texts(); assert near(ink('4/15')[0], C['green']) and near(ink('9/34')[0], C['gold']) and '336/480' not in t and '33%' in t, t
    m.press(*['down'] * 5); assert 'Completionist: 336 of 480 cards' in m.texts()
def test_clothing_page():   # each kind with its own gold number and bar; from which chapter on is said once, at the category
    m = Menu(); p = next(x for x in vals_of(m.pages) if x.get('name') == 'Clothing'); L = vals(p.get('lines')); about = 'Only from chapter 2 on.'; p.set('about', about); gold = tuple(v / 255 for v in (255, 206, 84))
    for i, l in enumerate(L): l.d.pop('gold', None); l.d.pop('green', None); l.set('value', f'{i}/40'); l.set('bar', T(n=i, of=40)); l.set('done', False)
    L[2].set('value', '7 owned'); L[2].d.pop('bar'); m.press(*['tab_right'] * 8); t = m.texts(); m.inside(); assert '3/40' in t and '7 owned' in t, t
    ink = lambda x: [tuple(a[4:7]) for n, a in m.ops if n == 'draw_text_px' and a[2] == x][0]; assert all(abs(a - b) < 1e-6 for a, b in zip(ink('3/40'), gold)), ink('3/40')
KINDS = [('Tops', 'clothes'), ('Pants', 'pants'), ('Jackets', 'jacket'), ('Shoes', 'shoes'), ('Swimwear', 'swim'), ('Hats', 'hat'), ('Jewelry', 'watch'), ('Dresses', 'dress'), ('Glasses', 'stalls'), ('Masks', 'mask')]
def wears(who, have, all_, known=True, early=False, gap=False, kinds=(), names=()):
    return T(name=who, have=have, all=all_, known=known, early=early, gap=gap, kinds=T([T(name=a, icon=b, n=n) for (a, b), n in zip(KINDS, kinds)]), names=T([T(name=a, icon=b) for a, b in names]))
def at_shop(l, j, lang=lambda x: x, **k):   # the details of a clothing store, in place of the watches
    m = Menu(lang=lang, **k); m.press('tab_right', 'tab_right', 'down', 'down', 'accept', 'accept', 'down'); s = m.picked(); s.set('shop', True); s.set('name', 'Mid 3'); s.set('count', '96/296'); s.set('card', T(['Lucia: 1/2', 'Jason: 1/2'])); s.set('note', ''); s.get('cat').set('name', 'Clothing Stores'); m.hosted.set('clothes', T(info=lambda q, who: l if who == 'L' else j)); m.press('down', 'up'); m.frame(); return m
FULL = lambda: (wears('Lucia', 78, 174, kinds=(30, 20, 14, 11, 8, 6, 4, 3)), wears('Jason', 40, 122, kinds=(40, 22, 10, 5, 3, 2)))
def test_clothing_store():   # a table for each of the two, with all eleven kinds in the same order, also where nothing is missing
    ALL = ['Tops', 'Jackets', 'Pants', 'Dresses', 'Swimwear', 'Shoes', 'Hats', 'Masks', 'Glasses', 'Jewelry', 'Other']
    m = at_shop(*FULL()); t = m.texts(); m.inside(); assert t.count('MISSING') == 2 == t.count('KIND') == t.count('COLLECTED') and {'78/174', '40/122', '30', '40'} <= set(t) and all(t.count(x) >= 2 for x in ALL) and 'DESCRIPTION' not in t, t; assert [x for x in t if x in ALL][:11] == ALL
    m = at_shop(wears('Lucia', 9, 12, kinds=(3,)), wears('Jason', 0, 9, known=False)); t = m.texts(); m.inside(); assert {'9/12', '?/9', 'Play as Jason once', '3'} <= set(t) and t.count('MISSING') == 1, t
    m = at_shop(wears('Lucia', 12, 12), wears('Jason', 0, 0)); t = m.texts(); assert '12/12' in t and 'Nothing here' in t and '0/0' in t, t
    m = at_shop(wears('Lucia', 0, 5, gap=True), wears('Jason', 0, 9, known=False, early=True)); t = m.texts(); assert 'Could not be read' in t and 'Clothes are tracked from chapter 2 on.' in t and '0/5' not in t, t
    for c in TEXTS.codes():
        w = TEXTS.language(c); m = at_shop(*FULL(), lang=lambda s: w.get(s, s)); t = m.texts(); m.inside(); assert {'78/174', '40/122'} <= set(t) and not any(x.endswith('...') for x in t[:t.index('LEONIDA')] if x), (c, t)
def test_brake():
    m = Menu(teleport=True); m.device = 'pad'; m.press('tab_right', 'tab_right', 'down', 'down', 'accept', 'accept', 'down'); m.press(); a = lambda x: [o[7] for n, o in m.ops if n == 'draw_text_px' and o[2] == x][0]; assert a('Teleport') == a('Show on map') == 1
    m.rolling = True; m.tick(); m.frame(); assert a('Teleport') == a('Show on map') == 0.45 and a('Set route') == 1
def test_other_languages():   # all pages stay on the top bar, all hints on the bottom one
    for l in ('de', 'es', 'pt', 'ro'):
        w = TEXTS.language(l); m = Menu(lang=lambda t: w.get(t, t), teleport=True)
        for keys in ((), ('tab_right', 'tab_right'), ('down', 'down', 'down', 'accept'), ('back', 'down', 'accept'), ('sets',), ('back', 'back', *['down'] * 2, 'accept'), ('back', *['up'] * 6, 'accept', 'reveal')): m.press(*keys); m.inside()
        foot = [a[3] for n, a in m.ops if n == 'draw_text_px' and a[2] == w['Navigate']]; print('     ', l, 'hints in size', foot[0]); assert foot[0] >= 16 and 'LEONIDA' in m.texts() and 'COLLECTIBLES' in m.texts() and w['Nature & Sea'] in m.texts() and w['Crime'] in m.texts()
def flamingos(m, got=67, says=70):   # a list whose two counts differ, at the end of the third page
    c = T(id='flamingo', name='Flamingos', spots=T([T(id=f'flamingo-{i}', name=f'Flamingo {i}', note='', dist=100.0 + i, x=1.0, y=2.0, z=3.0, nowhere=False) for i in range(125)]), found=got, total=125, live=T([1]), seen=says)
    for i, x in enumerate(vals(c.get('spots'))): x.set('cat', c); i < got and m.found.set(x.get('id'), True)
    m.lists.set('flamingo', c); p = vals(m.pages)[2].get('lines'); l = T(name='Flamingos', cat='flamingo', group=2, raw=says, pct='x', of=100, value='70/100', part=0.7, green=T(n=says, of=100, part=says / 100, known=True), gold=T(n=got, of=125, part=got / 125, known=True), hint='Shoot the pink ones with a black and white beak.')
    p.set(p.n() + 1, l); return p.n()
def test_how_it_is_counted():
    m = Menu(); n = flamingos(m); m.press('tab_right', 'tab_right', *['down'] * (n - 1)); t = m.texts(); m.inside()
    assert 'HOW THIS SUBCATEGORY IS COUNTED' in t and '70' in t and '67' in t and '3 not marked as collected yet' in t and 'WHY' in t and 'WHAT YOU CAN DO' in t, t
    m.press('accept'); assert 'HOW THIS SUBCATEGORY IS COUNTED' not in m.texts(); m.press('back'); assert 'HOW THIS SUBCATEGORY IS COUNTED' in m.texts()
    m = Menu(); n = flamingos(m, 70); m.press('tab_right', 'tab_right', *['down'] * (n - 1)); assert 'Both counts match' in m.texts()
    for l in ('de', 'es', 'pt', 'ro'):
        w = TEXTS.language(l); m = Menu(lang=lambda t: w.get(t, t)); n = flamingos(m); m.press('tab_right', 'tab_right', *['down'] * (n - 1)); m.inside(); assert w['How this subcategory is counted'].upper() in m.texts() and 'WHY' not in m.texts(), l
def test_no_layer():
    m = Menu(); assert one(m.wide.get('on')()) is True; [m.tick() for _ in range(31)]; assert not one(m.wide.get('on')()); m.frame(); assert one(m.wide.get('on')()) is True
    m.set.set('wide', False); assert one(m.wide.get('on')())   # saved by an older version, which had a setting for it
def jobs(m, cat, name, marks, at=1):   # gang operations or banks, in place of the watches
    data = (LIB / 'leonidacollectibles_data.luau').read_text(encoding='utf-8').split('{ id = "%s"' % cat)[1].split('\n    } }')[0]; q = T(id=cat, name=name, spots=T(), needs=True)
    for i, (sid, n) in enumerate(re.findall(r'\{ "([^"]+)", [^"]+"([^"]+)" \}', data)): q.get('spots').set(i + 1, T(id=sid, name=n, cat=q, note='', key=1, dist=240.0 + i * 370, x=1.0, y=2.0, z=3.0, nowhere=False))
    m.lists.set(cat, q); m.marks.update(marks); m.pages.get(3).get('lines').get(3).set('cat', cat); m.pages.get(3).get('lines').get(3).set('name', name)
    for i, s in enumerate(vals(q.get('spots'))): m.needs.get('look')(s, T(['ganglocationcleared', 0.0, float(i), 1.0] if cat == 'gang' else ['robbed', float(i), 9.0, 1.0]), 0.0)
    m.press('tab_right', 'tab_right', 'down', 'down', 'accept', *['down'] * (at - 1))
GANG_MARKS = {(0x0e3a164e, 1, 0x1a4b1e08): 1, (0x6112a557, 1, 0x1a4b1e08): 0x15c91700, (0x0e3a164e, 6, 0x28c1baf5): 1, (0x6112a557, 6, 0x28c1baf5): 0x06986915, (0x0e3a164e, 6, 0x1a4b1e08): 1, (0x6112a557, 6, 0x1a4b1e08): 0x15c91700}
def test_jobs():
    m = Menu(); jobs(m, 'gang', 'Gang Operations', {}); t = m.texts(); assert 'NEEDED TO COMPLETE' in t and any(x.startswith('0 of ') and x.endswith(' taken') for x in t) and 'ALSO NEARBY' not in t; m.inside()   # more than half full: nothing from close by
    m = Menu(); jobs(m, 'gang', 'Gang Operations', GANG_MARKS, 2); t = m.texts(); i = next(k for k, s in enumerate(vals(m.list), 1) if s is m.picked()); assert any(x.endswith(' taken') and ' of ' in x for x in t); m.inside()
    for _ in range(38): m.press('down'); m.inside(); assert 'NEEDED TO COMPLETE' in m.texts(), m.picked().get('name')
    m = Menu(); jobs(m, 'bank', 'Bank Jobs', {i: 0x80200 for i in range(0, 22, 3)}); t = m.texts(); assert '1 of 3 taken' in t and 'Vault' in t and t.count('Not taken') == 2 and not any('Robbery' in x for x in t), t
    for _ in range(21): m.press('down'); m.inside()
def show_pages():
    OUT.mkdir(exist_ok=True); [(OUT / f.name).write_bytes(f.read_bytes()) for f in LIB.glob('*.png')]; go = ['tab_right', 'tab_right']
    def lang(l): w = TEXTS.language(l); return lambda s: w.get(s, s)
    for name, keys, kw in (('next', [], {}), ('cats', go + ['left'], {}), ('lists', go + ['down'] * 2 + ['map'] + ['down'] * 3 + ['map', 'up'], dict(pad=1)), ('lists_green', go + ['down'] * 5, dict(complete=False)), ('cards', go + ['down'] * 5 + ['accept', 'accept', 'down', 'down'], dict(pad=1)), ('cars', go + ['down'] * 4 + ['accept', 'down', 'accept', 'down'], {}), ('cars_panel', go + ['down'] * 4 + ['accept', 'sets'], {}),
            ('watches_paper', go + ['down'] * 2 + ['accept', 'accept', 'down', 'show', 'show'], dict(theme_name='paper')), ('settings', ['tab_left', 'down'], {}), ('binds', ['tab_left', 'left', 'right', 'accept', 'down'], dict(pad=1)), ('trophies', ['tab_left', 'tab_left', 'down'], {}), ('better', None, dict(_id='s-bourbon-windsor', _cat='standout')), ('variant', None, dict(_id='k-b1ac303b', _cat='variant')), ('better_de', None, dict(_id='k-7bad172a', _cat='standout', l='de')), ('chino', None, dict(_id='s-sals-chino', _cat='standout')), ('chino_ru', None, dict(_id='s-sals-chino', _cat='standout', l='ru')), ('scope', None, dict(_id='k-d6f81ae', _cat='variant')), ('scope_paper', None, dict(_id='k-1fff4d15', _cat='variant', theme_name='paper')), ('lists_ru', go + ['down'] * 5, dict(l='ru')), ('chino_night', None, dict(_id='s-sals-chino', _cat='standout', theme_name='night')), ('german', go + ['down'] * 5, dict(l='de')), ('missions', go + ['accept'], {})):
        i, c = kw.pop('_id', None), kw.pop('_cat', None)
        if i: keys = go + ['down'] * 4 + ['accept']; kw['vehicle_sets'] = False
        pad = kw.pop('pad', None); l = kw.pop('l', None); m = Menu(**kw, **(dict(lang=lang(l)) if l else {})); m.device = 'pad' if pad else 'keyboard'; m.press(*keys)
        if i:
            m.set.set(c + '_sets', False); m.folds.get('off').set(c, True); m.cat.set('id', c); m.tick(); m.press(); m.host['lists'].set('weapon', T(id='weapon', spots=T([T(id='g-pistol_civilian_default', name='Scorpio Nipper .38')]))); H = load('leonidacollectibles_hover'); q = [m.lang if hasattr(m, 'lang') else lambda s: s, lang(l) if l else lambda s: s][1]; m.only.update({(i, what): (one if what != 'looks' else lambda r: r)(H.get('unique')(i, q, what)) for what in ('gain', 'keep', 'looks')}); m.picked().set('id', i); m.press('down', 'up')
        m.frame(); m.page_html(name)
    for n, i, theme in (('gang', 2, 'vice'), ('gang_long', 5, 'paper'), ('gang_bare', 9, 'night')): m = Menu(theme_name=theme); jobs(m, 'gang', 'Gang Operations', GANG_MARKS, i); m.frame(); m.page_html(n)
    m = Menu(also=True); jobs(m, 'bank', 'Bank Jobs', {}); m.frame(); m.page_html('bank')
    for n, a, k in (('shop', FULL(), {}), ('shop_small', (wears('Lucia', 9, 12, names=(('Straw Hat (Red)', 'hat'), ('Long-Sleeved Oversized Cotton Shirt With Print (Blue And White)', 'clothes'), ('Ring', 'watch'))), wears('Jason', 0, 9, known=False)), dict(theme_name='paper')), ('shop_ru', FULL(), dict(lang=lang('ru')))): at_shop(*a, **k).page_html(n)
    for name, pad, q in (('search_pad', 1, 'super'), ('search_keys', 0, 'watch')): m = Menu(); m.device = 'pad' if pad else 'keyboard'; m = at_search(pad); m.find.type(q); m.device = 'pad' if pad else 'keyboard'; m.press(*['accept'] * pad); m.page_html(name); m.device = 'keyboard'; m.find.done(); m.press('down', 'down', 'down', 'down'); m.page_html(name + '_done')
def test_described():   # the game's description and our hint, for the page of an entry
    f = lambda *a: tuple(SPLIT(*a))
    assert f('c', 'A car.', '', False) == ('A car.', '') and f('c', 'A car.; By the road.', 'Look.', False) == ('A car.', 'By the road. Look.') and f('c', 'Set: X; A car.', '', False) == ('A car.', 'Set: X.')
    assert f('n', 'By the road.', 'A car.', False) == ('A car.', 'By the road.') and f('n', 'A car.', '', True) == ('A car.', '') and f(False, 'By the road.', 'Look.', False) == ('', 'By the road. Look.') and f('c', 'Look.', '', True) == ('', 'Look.')
    words = Menu().words; bad = [i for i, h in OFFICIAL.items() if h == 'c' and len(words.get(i, '')) > 1 and len(re.sub('^Set: [^;]*; ', '', words[i][1:]).split('; ')[0]) < 20]; assert not bad, bad
if __name__ == '__main__':
    if OUT: show_pages()
    else:
        import subprocess; names = [n for n, f in list(globals().items()) if n.startswith('test_') and callable(f)]   # all at the same time, six at once
        if one_test: globals()[one_test](); print('ok  ', one_test); sys.exit()
        from concurrent.futures import ThreadPoolExecutor
        with ThreadPoolExecutor(6) as pool: done = list(pool.map(lambda n: subprocess.run([sys.executable, '-X', 'utf8', '-I', __file__, '--test', n], capture_output=True, text=True, encoding='utf-8'), names))
        for n, r in zip(names, done): print(r.stdout.rstrip() if r.returncode == 0 else f'FAIL {n}' + chr(10) + r.stderr.strip()[-160:])
        sys.exit(any(r.returncode for r in done))
