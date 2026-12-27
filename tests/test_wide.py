"""The wide menu without the game: its keys, what it shows and that nothing leaves the panel.
usage: python -X utf8 -I tests/test_wide.py [folder for pages to look at] [folder of the pictures]"""
import html, json, math, re, struct, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); sys.dont_write_bytecode = True
from minilua import Lua, Table as T, show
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
    def of(s, text, size): return sum(s.w.get(ord(c), 0.55) if s.w else guess_width(c) for c in text) * size
def guess_width(c):   # without that font, such as on GitHub's Linux: about as wide as it is there
    return 0.25 if c in " .,:;'!|()[]ilIj" else 0.36 if c in '-frt/"' else 0.88 if c in 'mMW@%' else 0.66 if c.isupper() else 0.55
FONTS = [Font('C:/Windows/Fonts/' + f) for f in ('segoeui.ttf', 'seguisb.ttf', 'segoeuib.ttf')]
def pat(p):
    out, i = '', 0
    while i < len(p):
        if p[i] == '%': i += 1; out += {'s': r'\s', 'S': r'\S', 'd': r'\d', 'a': 'A-Za-z' if out.rfind('[') > out.rfind(']') else '[A-Za-z]', 'p': r'!-/:-@\[-`{-~'}.get(p[i], re.escape(p[i]))
        else: out += '\\|' if p[i] == '|' else p[i]
        i += 1
    return re.compile(out)
def base():
    b = lambda s: s.encode('utf-8', 'surrogateescape'); t = lambda s: s.decode('utf-8', 'surrogateescape')
    def sub(s, i, j=-1): r = b(s); n = len(r); i = int(i); j = int(j); i = max(1, i if i >= 0 else n + i + 1); j = j if j >= 0 else n + j + 1; return t(r[i - 1:j])
    def find(s, p, i=1, plain=None):
        at = s.find(p, int(i) - 1) if plain else (lambda m: m.start() if m else -1)(pat(p).search(s, int(i) - 1)); return None if at < 0 else [at + 1, at + len(p)]
    def match(s, p): m = pat(p).search(s); return None if not m else list(m.groups()) or m[0]
    def gmatch(s, p):
        return (list(m.groups()) or [m[0]] for m in pat(p).finditer(s))
    def srt(l, f=None):
        import functools; f = f or (lambda a, c: a < c); v = vals(l); v.sort(key=functools.cmp_to_key(lambda a, c: -1 if one(f(a, c)) else 1 if one(f(c, a)) else 0)); [l.set(i + 1, x) for i, x in enumerate(v)]
    def insert(l, *a): l.set(l.n() + 1, a[0]) if len(a) == 1 else ([l.set(i + 1, l.get(i)) for i in range(l.n(), int(a[0]) - 1, -1)], l.set(a[0], a[1]))
    def remove(t, i=None):
        n = t.n(); i = int(i or n); v = t.get(i); [t.set(k, t.get(k + 1)) for k in range(i, n)]; t.set(n, None); return v
    def fmt(f, *a):
        a = [int(v) if isinstance(v, float) and c in 'dx' else show(v) if c == 's' else v for c, v in zip(re.findall(r'%[.\d]*([a-z])', f), a)]; return f % tuple(a)
    def gsub(s, p, r): return list(pat(p).subn(lambda m: r, s))
    return dict(math=T(sqrt=math.sqrt, floor=lambda x: math.floor(x), ceil=lambda x: math.ceil(x), min=min, max=max, abs=abs, huge=1e308), table=T(remove=remove, insert=insert, sort=srt, clear=lambda l: l.d.clear(), concat=lambda l, s='': s.join(map(show, vals(l)))),
        string=T(sub=sub, find=find, match=match, gmatch=gmatch, gsub=gsub, format=fmt, byte=lambda s, i=1: (lambda r: r[int(i) - 1] if int(i) <= len(r) else None)(b(s)), upper=str.upper, len=lambda s: len(b(s))),
        ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)), pairs=lambda t: ([k, v] for k, v in list(t.d.items())), type=lambda v: 'nil' if v is None else 'table' if isinstance(v, T) else 'string' if isinstance(v, str) else 'number' if isinstance(v, (int, float)) and not isinstance(v, bool) else 'other',
        pcall=pcall, tostring=show, tonumber=lambda v, b=10: (float(v) if b == 10 else float(int(v, int(b)))) if v else None)
def pcall(f, *a):
    try: return [True, one(f(*a))]
    except Exception as e: return [False, str(e)]
def load(name, **more):
    if name.startswith('completionist_about_'): return T(**{'m-vitello': 'High-end supercar.'} if name.endswith('_en') else {'m-vitello': 'Supersportwagen.'}) if name[-2:] in ('en', 'de') else 1 / 0
    G = base(); G['vise'] = T(); G.update(more); G['require'] = lambda n: load(n); return one(Lua(G).run((LIB / f'{name}.luau').read_text(encoding='utf-8'), name))
def about():
    out = {}
    for f in sorted(LIB.glob('completionist_cards*.luau')): out.update(dict(re.findall(r'(?m)^(\S+) (.*)$', f.read_text(encoding='utf-8').split('text = "')[1].rsplit('" }', 1)[0].replace('\\n', '\n'))))
    return out
PIC = dict(re.findall(r'(?m)^(\S+) (\S+ \d+ \d+)$', (LIB / 'completionist_pictures.luau').read_text(encoding='utf-8').replace('\\n', '\n')))
LOOK = (LIB / 'completionist_look.luau').read_text(encoding='utf-8')
def theme(n):
    c = {k: T([float(v) for v in v.split(',')]) for k, v in re.findall(r'(\w+) = \{ ([\d., ]+) \}', re.search(r'    ' + n + r' = \{(.*?)\} \},', LOOK, re.S)[1] + ' }')}; c['fold'] = T(vals(c['track'])[:3] + [0.045]); light = n == 'paper'; c['green'] = T([29.0, 122.0, 62.0, 1.0] if light else [95.0, 211.0, 138.0, 1.0]); c['gold'] = T([143.0, 92.0, 0.0, 1.0] if light else [255.0, 206.0, 84.0, 1.0]); return D(c)
vals_of = lambda t: list(t.d.values())
BINDS = dict(extra_key='F', extra_pad='Y', alt_key='SPACE', alt_pad='X', map_key='M', map_list_pad='LT', show_key='V', show_pad='View', sets_key='G', sets_pad='RS', next_key='N', next_pad='RS', reveal_key='R', reveal_pad='RS', code_key='C', code_pad='LS', teleport_key='T', teleport_pad='RT')
KEYS_, PADS_ = ['F', 'SPACE', *'GMVNRCT'], ['X', 'Y', 'LT', 'RT', 'View', 'LS', 'RS']
class Menu:
    def __init__(s, theme_name='vice', lang=lambda w: w, w=1920, h=1080, pages=None, **set_):
        s.pressed, s.held, s.log, s.ops, s.clip, s.asking, s.size = T(), T(), [], [], [], None, (w, h); s.at, s.page, s.line, s.cat, s.open_line, s.list, s.spot, s.filter = 'line', 1, 1, None, None, T(), 1, 1
        s.found, s.shades, s.revealed, s.target, s.device = T(), {}, T(), None, 'keyboard'; s.set = T(hint=0, story=True, titles=False, teleport=False); s.set.d.update(set_); s.set.set('theme', theme_name); s.lists, s.L = T(), lang
        s.linked, s.missions, s.words, s.folds = load('completionist_linked'), load('completionist_missions'), about(), load('completionist_folds'); s.home, s.rolling = load('completionist_home'), False; s.cars = load('completionist_vehicles'); s.cars.get('load')(s.set, s.set); s.make_lists(); s.pages = pages or s.make_pages()
        F = lambda f, *a: fmt_(lang(f), *a); fmt_ = base()['string'].get('format')
        s.missions.get('use')(T(found=s.found, read=lambda *a: 1 if s.done(a[2]) else 0, task=lambda c: False, set=s.set, F=F)); s.missions.get('look')()
        NAMES = dict(sets='G', up='Arrows', down='Arrows', left='Arrows', right='Arrows', accept='Enter', back='Backspace', alt='Space', extra='F', tab_left='Q', tab_right='E', map='M', show='V', next='N', reveal='R', code='C', teleport='T')
        PAD = dict(sets='RS', up='D-pad', accept='A', back='B', alt='X', extra='Y', tab_left='LB', tab_right='RB', map='LT', show='View', next='RS', reveal='RS', code='LS', teleport='RT')
        PS = dict(sets='R3', up='D-pad', accept='\u00d7', back='O', alt='Square', extra='Triangle', tab_left='L1', tab_right='R1', map='L2', show='Share', next='R3', reveal='R3', code='L3', teleport='R2')
        state = T(pressed=s.pressed, held=s.held); I = T(state=state, pressed=lambda a: s.pressed.get(a) is True, held=lambda a: s.held.get(a) is not None, device=lambda: s.device, name=lambda a: (PS if getattr(s, 'ps', False) else PAD if s.device == 'pad' else NAMES).get(a, a))
        ART = (LIB / 'completionist_art.luau').read_text(encoding='utf-8'); n = {k: int(v) for k, v in re.findall(r'\b(w|h|cell|cols) = (\d+)', ART)}; art = T(names=T(re.findall(r'^\s+"(\w+)"', ART, re.M)), **n)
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
        def picture(i): p = PIC.get(i); return [f'completionist_game/{p.split()[0]}.jpg', *map(float, p.split()[1:])] if p else None
        def row(l, on): return T(label=lang(l.get('name')), value=lang(l.get('value') or '-'), icon=l.get('icon') or l.get('cat') or 'check', on=on, part=None if l.get('set') else l.get('part'), done=l.get('done'), set=l.get('set') is not None, tint=None)
        def go_to(p, l): s.log.append(('go', p.get('name'), l and l.get('name'))); s.shut(); s.page = vals(s.pages).index(p) + 1; s.line = vals(p.get('lines')).index(l) + 1 if l else 1
        def ui(name): return lambda *a: s.op(name, a)
        s.counts = load('completionist_counts'); s.counts.get('use')(T(lists=s.lists, found=s.found, ticked=T(), linked=s.linked, L=lang, F=F, read=lambda i: i not in ('gym',), key=lambda: I.get('name')('alt'), gangs=lambda: 0))
        s.binds = load('completionist_binds'); [s.set.set(i, v) for i, v in dict(key='F3', pad='down', near_key='off', near_pad='up', hover_key='H', hover_pad='right', mark_key='Y', map_pad=True, icons_key='J', icons_pad='sticks', **BINDS).items() if s.set.get(i) is None]
        def rebind(x, by): c = [q.get(1) for q in vals(x.get('choices'))]; s.set.set(x.get('id'), c[(c.index(s.set.get(x.get('id'))) + int(by)) % len(c)]); s.binds.get('refresh')()
        opt = lambda i, *c: T(id=i, hint='What ' + i + ' does.', choices=T([T([v, n]) for v, n in c])); F3 = [('F3', 'F3'), ('F6', 'F6'), ('F9', 'F9')]; way = [(w, 'R3 + ' + w.capitalize()) for w in ('down', 'up', 'left', 'right')]; off = [('off', 'Off')]
        s.binds.get('use')(T(set=s.set, change=rebind, settings=T([opt('key', *F3), opt('near_key', *off, *F3), opt('pad', *way), opt('near_pad', *off, *way), opt('hover_key', ('H', 'H'), ('F9', 'F9'), *off), opt('hover_pad', *way[2:], *off), opt('mark_key', ('Y', 'Y'), ('K', 'K'), *off), opt('map_pad', (True, 'Y'), ('LS', 'LS'), (False, 'Off')), opt('icons_key', ('J', 'J'), ('K', 'K'), *off), opt('icons_pad', ('sticks', 'L3 + R3'), ('LS', 'LS'), *off), *[opt(i, *[(v, v) for v in (KEYS_ if i.endswith('_key') else PADS_)], *off) for i in BINDS]])))
        s.near = load('completionist_near'); s.near.get('use')(T(all=T([c for c in vals_of(s.lists) if c.get('id') not in ('vehicle',)]), found=s.found)); s.version = 0
        s.needs = load('completionist_jobs'); s.marks = {}; s.needs.get('use')(T(lists=D({i: s.lists.get(i) or T() for i in ('gang', 'bank', 'payday', 'smash')}), found=s.found, L=lang, F=F, language=lambda: 'en', stat=lambda b, o, q: float(s.marks.get((int(b), int(o), int(q)), 0)), flags=lambda o: float(s.marks.get(int(o), 0))))
        host = s.host = dict(needs=s.needs, pad_name=lambda n: n, binds=s.binds, others=lambda x: s.near.get('others')(x, 3), version=lambda: s.version, counts=s.counts, cars=s.cars, list=lambda: s.list, capitals=str.upper, folds=s.folds, mask=s.missions.get('mask'), set=s.set, art=art, linked=s.linked, Input=I, missions=s.missions, search=T(cat=T(id='search'), query='', wanted=False), PAGES=s.pages, lists=s.lists, found=s.found, stats=load('completionist_stats'), revealed=s.revealed, C=theme(theme_name), L=lang, F=F,
            distance=lambda x, *_: x.get('dist'), where=lambda x: '' if x.get('nowhere') else f"{x.get('dist') / 1000:.1f} km NW", vague=lambda x: False, by_set=lambda on: s.set.set('card_sets', on), nearest=lambda c, *_: next((x for x in vals(c.get('spots')) if not s.found.get(x.get('id'))), None),
            can_map=lambda c: not c.get('mixed') and not c.get('missions'), on_map=lambda c: s.shades.get(c.get('id')) == s.filter, going=lambda x: s.target is x and x is not None, set_target=go, drop_target=lambda: setattr(s, 'target', None), build=s.build, mark=lambda x: 'auto' if s.found.get(x.get('id')) else None, recorded=lambda x: x.get('key') is not None,
            icon=lambda l: l.get('icon') or l.get('cat') or 'check', ready=lambda f, x, y: True, line_row=row, inner_row=row, fold=lambda: [0, 0], row=lambda: s.line, tick=tick, home=s.home, rolling=lambda: s.device == 'pad' and s.rolling, parts=lambda p: [0.82, 0.553] if p.get('tab') else [None, 0.4] if p.get('name') == 'Trophies' else [], overall=lambda: [0.687, 0.5512], go=go_to, old=s.old, asking=lambda: s.asking, at=lambda: s.at, to=lambda w: setattr(s, 'at', w), said=lambda r: None,
            state=lambda: [s.page, s.line, s.cat, s.list, s.spot, s.which()], open_line=lambda: s.open_line, open=s.open, shut=s.shut, line=lambda i: setattr(s, 'line', int(i)), pick=pick, filter=filt, map=shade, shown=lambda i: i in s.shades, shaded=lambda x: False, touring=lambda: False, show_code=code, teleport=lambda x: say('teleport')(x),
            picture=picture, clue=lambda i: s.words.get(i, ' ')[1:].replace('\\"', '"'), colour=color, xbox=lambda: s.device == 'pad' and not getattr(s, 'ps', False), title=lambda p, short=None: (lambda n: lang('Tab: ' + n) if short and lang('Tab: ' + n) != 'Tab: ' + n else lang(n))({'Places': 'Exploration'}.get(p.get('name'), p.get('name'))), page_icon=lambda p: 'nextup', pages_n=lambda: s.pages.n())
        v = T(ui=T(viewport_size=lambda: [float(w), float(h)], measure_text_px=lambda t, size, weight=0: [FONTS[int(weight or 0)].of(t, size), size], **{n: ui(n) for n in ('draw_rect', 'draw_line', 'draw_rect_gradient', 'draw_text_px', 'draw_image', 'push_clip_rect', 'pop_clip_rect')}), perf=T(now_ms=lambda: s.now)); s.now = 0.0
        s.vise = v; s.wide = load('completionist_wide', vise=v); s.wide.get('use')(D(host)); s.home.get('use')(D(host)); s.cars.get('use')(T(set=s.set, found=s.found, linked=s.linked, L=lang, keep=say('kept'), by_name=lambda l, c: (lambda v: [l.set(i + 1, x) for i, x in enumerate(v)])(sorted(vals(l), key=lambda x: x.get('name'))))); s.frame(); s.tick()
    def done(s, code): return code in s.known
    def make_lists(s):
        acts = (LIB / 'completionist_activities.luau').read_text(encoding='utf-8'); names = s.linked.get('names')
        def cat(id_, name, rows, **k):
            c = T(id=id_, name=name, spots=T(), found=0, total=len(rows), **k)
            for i, (sid, n) in enumerate(rows): c.get('spots').set(i + 1, T(id=sid, name=n, cat=c, note='', dist=240.0 + i * 37, x=1.0, y=2.0, z=3.0, nowhere=False))
            s.lists.set(id_, c); return c
        watches = re.findall(r'^\{ "(watch-[^"]+)"', acts, re.M); cat('watch', 'Luxury Watches', [(i, names.get(i) or i) for i in watches])
        cat('playlist', 'Playlists', [(i, names.get(i)) for i in re.findall(r'^\{ "(playlist-[^"]+)"', acts, re.M)])
        part = (LIB / 'completionist_lists.luau').read_text(encoding='utf-8').split('id = "vehicle"')[1].split('\n{ id = ')[0]; c = cat('vehicle', 'Vehicles', [(i, n.replace('\\"', '"')) for i, n in re.findall(r'^\{ "([^"]+)", "((?:[^"\\]|\\.)*)"', part, re.M)]); [x.set('nowhere', True) for x in vals(c.get('spots'))]; [s.found.set(x.get('id'), True) for i, x in enumerate(vals(c.get('spots'))) if i % 4]
        cards = re.findall(r'^\{ "(c-[^"]+)",.*?"((?:[^"\\]|\\.)*)".*note = "(Set: [^"]+)"', (LIB / 'completionist_data.luau').read_text(encoding='utf-8'), re.M); c = cat('card', 'Trading Cards', [(i, n.replace('\\"', '"')) for i, n, _ in cards]); [c.get('spots').get(k + 1).set('note', t) for k, (_, _, t) in enumerate(cards)]; [s.found.set(i, True) for k, (i, _, t) in enumerate(cards) if k % 3 == 0 or 'Backyard' in t]
        gyms = cat('gym', 'Gyms', [(f'gym-{i}', f'Gym number {i} with a rather long name for its row to see where it is cut, near the beach') for i in range(5)]); gyms.get('spots').get(1).set('code', '4827'); gyms.get('spots').get(1).set('note', 'Go in at the back.'); gyms.get('spots').get(2).set('key', 1)
        for c in vals(s.missions.get('cats')): s.lists.set(c.get('id'), c)
        s.known = {o for c in vals(s.missions.get('cats')) for x in vals(c.get('spots'))[:47] for o in vals(x.get('owners'))}
        for i in watches[:9]: s.found.set(i, True)
        s.linked.get('spread')(s.found)
    def make_pages(s):
        c = lambda n, of: T(n=n, of=of, part=n / of, known=True)
        def ln(name, cat, group, green, gold, **k): return T(name=name, cat=cat, group=group, green=green and c(*green), gold=c(*gold), value='%d/%d' % (green or gold), part=0.5, hint=k.pop('hint', 'What this list is about, in one line.'), **k)
        many = lambda: [ln('Story', 'mission', 1, (47, 92), (47, 92)), ln('Optional Tasks', 'task', 1, (31, 100), (80, 264)), ln('Luxury Watches', 'watch', 2, None, (9, 34)), ln('Playlists', 'playlist', 2, (1, 2), (1, 2), hint='The Sniper of La Perle: scan all 4 posters. The Vault Radio: scan any 1 of the 3 posters in The Vault nightclub.'), ln('Vehicles', 'vehicle', 2, (200, 200), (214, 282)), ln('Trading Cards', 'card', 2, (4, 15), (336, 480), units=T(['sets', 'cards'])), ln('Gyms', 'gym', 2, None, (2, 5)), ln('Vaults Hit', None, 2, (3, 8), (3, 8)), ln('Vehicles Fenced', None, 2, (104000, 200000), (104000, 200000), money=True), ln('Knife Flights', 'gym', 3, None, (2, 5), kind=True)]
        sets = T([T(name=f'Setting {i}', set=T(id=f's{i}'), value='On', hint='What this setting does, in a sentence that may well be longer than one line of the details.', part=0) for i in range(30)])
        tabs = ['Story & Tasks', 'Jobs', 'Activities', 'Discovery', 'Collectibles', 'Places']
        return T([T(name=n, tab=n in tabs, first=n == 'What Next', binds=True if n == 'Settings' else None, lines=sets if n in ('Settings', 'Trophies') else T(many() if n != 'Collectibles' else many() + many()[2:]) if n in tabs else T(many()[2:])) for n in ['What Next', *tabs, 'Missables', 'Clothing', 'Trophies', 'Settings']])
    def is_cars(s): return bool(s.cat) and s.cat.get('id') == 'vehicle'
    def which(s): return s.set.get('car_filter') if s.is_cars() else s.filter
    def build(s):
        c = s.cat; l = s.list; f = s.which()
        if c.get('missions'): s.missions.get('rows')(c, s.filter, l); s.spot = 2 if s.at == 'spot' and l.n() > 1 and s.spot == 1 else s.spot; return
        l.d.clear(); [l.set(i + 1, x) for i, x in enumerate(x for x in vals(c.get('spots')) if f == 3 or bool(one(s.linked.get('got')(x.get('id'), s.found))) == (f == 2))]; s.linked.get('once')(l); s.folds.get('off').set('card', True if s.set.get('card_sets') is False else None); at = None
        if s.is_cars(): s.cars.get('rows')(l, c)
        if one(s.folds.get('on')(c)): at = one(s.folds.get('rows')(c, l, s.found))
        s.spot = max(1, min(int(at or s.spot), l.n()))
    def open(s, cat, line): s.cat, s.open_line, s.at, s.spot = cat, line, 'spot', 1; s.build()
    def shut(s, *_): s.cat, s.open_line, s.at = None, None, 'line'
    def old(s, dt):
        k = [a for a, v in s.pressed.d.items() if v]; s.log.append(('old', *k))
        if s.asking:
            if 'accept' in k: [s.found.set(x.get('id'), True if s.asking.get('on') else None) for x in s.asking.get('what')]; s.linked.get('spread')(s.found); s.asking = None; s.build()
            elif 'back' in k: s.asking = None
        elif 'tab_right' in k or 'tab_left' in k: s.shut(); s.page, s.line = (s.page - 1 + (1 if 'tab_right' in k else -1)) % s.pages.n() + 1, 1
        elif 'down' in k or 'up' in k: s.line = (s.line - 1 + (1 if 'down' in k else -1)) % s.pages.get(s.page).get('lines').n() + 1
        elif 'back' in k: return False
        return True
    def op(s, name, a):
        a = [v for v in a]
        if name == 'push_clip_rect': s.clip.append(a)
        elif name == 'pop_clip_rect': s.clip.pop()
        s.ops.append((name, a)); return True
    def tick(s, dt=1 / 60): s.counts.get('tick')(dt); keep = one(s.wide.get('update')(dt)); (s.wide.get('show')(), s.wide.get('tick')(dt)); return keep is not False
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
            elif n == 'draw_text_px': x = {0: '', 1: 'transform:translateX(-50%);', 2: 'transform:translateX(-100%);'}[int(a[9])]; o.append(f'<div style="position:absolute;white-space:pre;left:{a[0]:.2f}px;top:{a[1]:.2f}px;{x}font:{(400, 600, 700)[int(a[8])]} {a[3]:.2f}px/1.33 \'Segoe UI\';color:{c(*a[4:8])}">{html.escape(a[2])}</div>')
            elif n == 'draw_image' and 'art.png' in a[0]: o.append(f'<div style="position:absolute;left:{a[1]:.2f}px;top:{a[2]:.2f}px;width:{a[3]:.2f}px;height:{a[4]:.2f}px;background:{c(*a[5:9])};-webkit-mask:url(completionist_art.png) 0 0/100% 100%"></div>')
            elif n == 'draw_image': o.append(f'<img src="file:///{str(Path(PICS).resolve()).replace(chr(92), '/')}/{a[0].split("/")[-1]}" style="position:absolute;left:{a[1]:.2f}px;top:{a[2]:.2f}px;width:{a[3]:.2f}px;height:{a[4]:.2f}px;opacity:{a[8]:.2f}">')
        (OUT / f'{name}.html').write_text(f'<!doctype html><meta charset=utf-8><body style="margin:0;width:{w}px;height:{h}px;position:relative;overflow:hidden;background:linear-gradient(120deg,#47637a,#c98a6a)">' + ''.join(o), encoding='utf-8')
    def inside(s):   # nothing outside the panel, no text over the edge of its column
        w, h = s.size; k = min(w / 1920, h / 1080); pw = max(a[0] + a[2] for n, a in s.ops if n == 'draw_rect') / k - s.ops[0][1][0] / k; assert 1499 < pw <= 1601, pw; x0, y0 = (w - pw * k) / 2 - 1, (h - 820 * k) / 2 - 1; clip = []
        for n, a in s.ops:
            if n == 'push_clip_rect': clip.append(a)
            elif n == 'pop_clip_rect': clip.pop()
            elif not clip and n in ('draw_rect', 'draw_rect_gradient', 'draw_text_px'):
                if n != 'draw_text_px': x, y, ww, hh = a[:4]
                else: ww = FONTS[int(a[8])].of(a[2], a[3]); x, y, hh = a[0] - ww * int(a[9]) / 2, a[1], a[3] * 1.33
                assert x >= x0 - 1 and y >= y0 and x + ww <= w - x0 + 1 and y + hh <= h - y0 + 1, (n, a, ww)
def test_keys():
    m = Menu(); m.press('tab_right', 'tab_right'); assert m.page == 3 and m.cat.get('id') == 'mission' and m.at == 'line'
    m.press('down', 'down'); assert m.line == 3 and m.cat.get('id') == 'watch' and m.wide.get('focus') == 'lists' and '25' not in m.texts()
    m.press('accept'); assert m.at == 'spot' and m.spot == 1; m.press('right', 'down'); assert m.spot in (2, 4, 5), m.spot
    m.press('left'); m.press('left'); assert m.at == 'line'; m.press('right', 'accept'); first = m.picked(); assert m.target is first and 'Remove route' in m.texts() and 'Set route' not in m.texts()
    m.press('accept'); assert m.target is None; m.press('map'); assert m.shades == {'watch': 1} and 'Off the map' in m.texts(); m.press('map'); assert m.shades == {}
    n = m.list.n(); m.press('alt'); assert m.asking and 'Cancel' in m.texts(); m.press('back'); assert not m.asking and m.list.n() == n; m.press('alt', 'accept'); assert m.list.n() == n - 1 and m.found.get(first.get('id'))
    m.press('show'); assert m.filter == 2 and m.list.n() == 34 - (n - 1); m.press('show', 'back'); assert m.at == 'line' and m.filter == 3; m.press('show'); assert m.press('back') is False
def test_teleport_only_when_on():
    m = Menu(); m.press('tab_right', 'tab_right', 'down', 'down', 'accept', 'teleport', 'teleport'); assert not m.log or all(x[0] != 'teleport' for x in m.log); assert not any('eleport' in t for t in m.texts())
    m = Menu(teleport=True); m.press('tab_right', 'tab_right', 'down', 'down', 'accept', 'teleport'); assert 'Press again to teleport' in m.texts() and all(x[0] != 'teleport' for x in m.log)
    m.press('right', 'teleport'); assert all(x[0] != 'teleport' for x in m.log); assert m.press('teleport') is False and m.log[-1] == ('teleport', m.picked().get('id'))
    m = Menu(teleport=True); m.press('tab_right', 'tab_right', 'down', 'down', 'accept', 'teleport'); [m.tick(0.5) for _ in range(9)]; assert m.press('teleport') is not False
def test_stick_buttons():   # RS and LS act when let go, and not as part of RS + D-pad
    m = Menu(); m.device = 'pad'; m.press('tab_right', 'tab_right', 'down', 'down', 'down', 'accept'); here = lambda: [t for t in m.texts() if 'place ' in t][0]; a = here()
    m.pressed.set('next', True); m.held.set('next', 0); m.tick(); m.pressed.d.clear(); m.frame(); assert here() == a; m.held.d.clear(); m.tick(); m.tick(); m.frame(); assert here() != a and 'place 2' in here()
    m.pressed.set('next', True); m.held.set('next', 0); m.tick(); m.pressed.d.clear(); m.pressed.set('down', True); m.held.set('down', 0); m.tick(); m.pressed.d.clear(); m.held.d.clear(); m.tick(); m.frame(); assert 'place 1' in here(), here()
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
    m = Menu(); m.press('tab_right', 'tab_right', *['down'] * 6, 'accept'); assert 'Show the code' in m.texts() and '4827' not in ' '.join(m.texts()); m.press('code'); assert 'Code: 4827' in m.texts(); m.press('down'); assert 'The game ticks this one itself.' in ' '.join(m.texts())
def test_stats():
    m = Menu(); m.press('tab_right', 'tab_right', *['down'] * 4, 'accept'); s = vals(load('completionist_stats').get(m.picked().get('id'))); t = m.texts(); assert 'Base Model Stats' in t and f'{s[0] / 10:.1f}' in t and str(int(s[5])) in t and str(int(s[6])) in t
def test_standouts_say_tbd():   # not the numbers of the base model
    m = Menu(); m.press('tab_right', 'tab_right', *['down'] * 4, 'accept'); m.cat.set('id', 'standout'); m.tick(); m.press(); t = m.texts(); assert 'Base Model Stats' not in t and 'Standout Stats' in t and t.count('TBD') == 7, t
def test_settings():
    m = Menu(); m.press('tab_left', 'down'); t = m.texts(); assert m.line == 2 and 'General' in t and 'Keybinds' in t and 'Open and close the menu' in t and 'F3' in t and 'What this setting does, in a sentence that may well be longer than one line of the details.' in ' '.join(t); m.inside()
    n = len(m.log); m.press('right', 'down', 'accept'); t = m.texts(); assert m.set.get('near_key') == 'F3' and one(m.binds.get('taken')('near_key')) == 'Open and close the menu' and m.binds.get('live').get('near_key') == 'off' and m.binds.get('live').get('key') == 'F3' and [x for x in t if x.startswith('Already used by')] and m.line == 2 and len(m.log) == n; m.inside()
    m.press('accept'); assert m.set.get('near_key') == 'F6' and m.binds.get('live').get('near_key') == 'F6' and not [x for x in m.texts() if 'Already' in x]
    m.press('up', 'right', 'accept'); assert m.set.get('pad') == 'up' and m.binds.get('live').get('near_pad') == 'off' and m.binds.get('live').get('pad') == 'up'   # the upper row wins
    m.press('back', 'down'); assert m.line == 3; m.press('right', 'tab_left'); assert m.page != 11; m.press('tab_right', 'down'); assert m.line == 2   # another page: back in the settings
    b = m.binds; m.set.set('key', 'F9'); m.set.set('near_key', 'F9'); m.set.set('hover_key', 'F9'); b.get('refresh')(); assert [b.get('live').get(i) for i in ('key', 'near_key', 'hover_key')] == ['F9', 'off', 'off']
    m = Menu(); m.device = 'pad'; m.press('tab_left', 'right'); assert 'R3 + Down' not in m.texts() and 'LB' in m.texts(); m.inside()
def test_all_binds():   # every action has a row, they scroll, and only what counts at the same time clashes
    m = Menu(); m.press('tab_left', 'right'); names = set(); b = m.binds
    for _ in range(int(one(b.get('count')()))): names |= set(m.texts()); m.inside(); m.press('down')
    want = [r.get('name') for r in vals(b.get('rows'))]; assert set(want[:-1]) <= names and want[-1] == 'Teleport' not in names, set(want) - names; m.set.set('teleport', True); m.press('up'); assert 'Teleport' in m.texts()
    live = lambda **k: ([m.set.set(i, v) for i, v in k.items()], b.get('refresh')(), {i: b.get('live').get(i) for i in k})[2]; assert all(b.get('live').get(i) == v for i, v in BINDS.items()) and b.get('live').get('icons_pad') == 'sticks'
    assert live(map_pad='LS')['map_pad'] == 'LS' and b.get('live').get('icons_pad') == 'off'; assert live(map_pad=False, icons_pad='LS')['icons_pad'] == 'LS'   # the menu's own LS is another time
    assert live(alt_pad='Y')['alt_pad'] == 'off' and live(alt_pad='X', code_pad='RS')['code_pad'] == 'off'; assert live(sets_key='J')['sets_key'] == 'J'; assert live(next_key='F')['next_key'] == 'off'; assert live(key='F9', hover_key='F9')['hover_key'] == 'off'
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
        m.wide = load('completionist_wide', vise=m.vise); m.wide.get('use')(D(m.host)); [m.wide.get('tick')(1.1) for _ in range(3)]; assert not order, 'asked for before the layer is up'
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
    asked, whole, end = [], [], []; n = load('completionist_near'); here = [0.0, 0.0]; n.get('use')(T(lists=T([a, b, c]), all=T([a, b, c]), found=found, at=lambda: here, spots=lambda cat, s: asked.append((cat.get('id'), [x.get('id') for x in vals(s)])), list=lambda cat: whole.append(cat.get('id')), done=lambda: end.append(1)))
    [n.get('tick')() for _ in range(4)]; asked.clear(); whole.clear(); n.get('tick')(); assert asked == [('a', ['a1']), ('b', ['b1', 'b2']), ('c', ['c1'])], asked
    found.set('b2', True); asked.clear(); n.get('tick')(); assert ('b', ['b1']) in asked and len(whole) == 1; [n.get('tick')() for _ in range(6)]; assert set(whole) == {'a', 'b', 'c'}   # a whole list each second
    here[0] = 5000.0; [n.get('tick')() for _ in range(4)]; asked.clear(); n.get('tick')(); assert not asked
    o = lambda: [x.get('spot').get('id') for x in vals(one(n.get('others')(a.get('spots').get(1), 3)))]; assert o() == ['b1']; found.set('b1', True); assert o() == []; found.d.clear(); assert o() == ['b2', 'b1']
def test_near_is_shown():
    m = Menu(); m.press('tab_right', 'tab_right', 'down', 'down', 'accept'); t = m.texts(); assert 'Also near this place' in t, t; one_ = t[t.index('Also near this place') + 2]; o = next(x for c in vals_of(m.lists) for x in vals(c.get('spots')) if one(m.linked.get('title')(x.get('name'))) == one_ and not m.found.get(x.get('id')))
    m.found.set(o.get('id'), True); m.linked.get('spread')(m.found); m.tick(); m.press(); t = m.texts(); assert one_ not in t[t.index('Also near this place'):], one_
def test_vehicles():   # to look things up: categories, orders, the panel, the game's own text
    m = Menu(teleport=True); to = ['tab_right', 'tab_right', *['down'] * 4]; m.press(*to, 'accept'); names = lambda: [x.get('name') for x in vals(m.list)]; text = lambda: ' | '.join(m.texts()); kind = lambda x: one(m.cars.get('kind_name')(x))
    assert m.list.n() == 282 and names() == sorted(names()) and 'Category: All vehicles' in m.texts() and 'Sort: Name' in m.texts() and 'Back to lists' in m.texts()
    for gone in ('Set route', 'Nearest', 'List on map', 'Teleport', 'Tour'): assert gone not in m.texts(), gone
    assert kind(m.picked()) in text(); n = len(m.log); m.press('extra', 'map', 'accept', 'teleport'); assert m.log[n:] == [] and m.target is None and not m.shades
    m.press('right', 'sets'); was = m.picked(); assert '211/282' in m.texts() and 'Sort by' in m.texts() and 'Close without a change' in m.texts() and 'Asphalt Handling' in m.texts() and m.texts().count('Browse') == 1
    m.press('show', 'alt', 'extra'); assert m.asking is None and m.which() == 3; m.press('back'); assert 'Sort by' not in m.texts() and m.at == 'spot' and m.picked() is was
    m.press('sets', 'right', 'right', 'accept'); assert {kind(x) for x in vals(m.list)} == {'Muscle Cars'} and m.list.n() == 25 and 'Category: Muscle Cars' in m.texts() and m.set.get('car_kind') == 2
    s = m.picked(); m.press('sets'); [m.press('down') for _ in range(7)]; p = m.cars.get('panel'); assert p.get('part') == 2, (p.get('part'), p.get('i')); [m.press('up') for _ in range(9)]; assert p.get('part') == 1 and p.get('i') <= 3
    while p.get('part') == 1: m.press('down')
    while (p.get('i') - 1) % 3: m.press('left')
    m.press('right', 'right', 'accept'); st = load('completionist_stats'); v = [st.get(x.get('id')).get(1) if st.get(x.get('id')) else -1 for x in vals(m.list)]; assert v == sorted(v, reverse=True) and m.picked() is s and 'Sort: Speed' in m.texts(), v
    assert f'Speed {st.get(m.picked().get("id")).get(1) / 10:.1f}' in m.texts()
    def pick(part, i): m.press('sets'); q = m.cars.get('panel'); q.set('part', part); q.set('i', i); m.press('accept')
    pick(2, 3); v = [st.get(x.get('id')).get(1) if st.get(x.get('id')) else 1e9 for x in vals(m.list)]; assert v == sorted(v) and m.set.get('car_up') is True   # the other way around
    pick(1, 1); assert m.list.n() == 282 and st.get(m.list.get(282).get('id')) is None and st.get(m.list.get(1).get('id')); pick(2, 9); assert st.get(m.list.get(282).get('id')) is None and m.set.get('car_up') is False and one(m.cars.get('value')(m.list.get(282))) == 'No stats' and one(m.cars.get('value')(m.list.get(1))).startswith('Street ')
    pick(2, 1); ids = [x.get('id') for x in vals(m.list)]; m.press('show'); assert m.which() == 1 and m.list.n() == 71 and m.filter == 1; m.press('show', 'show')
    m.set.set('car_kind', 7); m.build(); m.spot = next(i for i, x in enumerate(vals(m.list), 1) if x.get('id') == 'm-vitello'); m.tick(); m.press(); assert 'High-end supercar.' in m.texts() and [t for t in m.texts() if t.startswith('Supercars')]; m.set.set('lang', 'de'); m.tick(); m.press(); assert 'Supersportwagen.' in m.texts(); m.set.set('lang', 'es'); m.tick(); m.press(); assert 'High-end supercar.' in m.texts()
    m.press('sets', 'tab_right'); assert m.cars.get('panel') is None; m.press('tab_left', *['down'] * 4, 'sets'); assert m.at == 'spot' and 'Sort by' in m.texts()
    for bad in (T(car_kind=99, car_order='x', car_filter=0.5), T(car_order=0, car_kind=-1), None): q = T(); m.cars.get('load')(bad, q); assert (q.get('car_kind'), q.get('car_order'), q.get('car_up'), q.get('car_filter')) == (0, 1, True, 3)
    m = Menu(); m.device = 'pad'; m.press(*to, 'accept'); m.pressed.set('sets', True); m.held.set('sets', 0); m.tick(); m.pressed.d.clear(); m.pressed.set('down', True); m.held.set('down', 0); m.tick(); m.pressed.d.clear(); m.held.d.clear(); m.tick(); assert m.cars.get('panel') is None   # RS + D-pad is the menu's shortcut
def test_sets_fold():
    m = Menu(); to = ['tab_right', 'tab_right', *['down'] * 5, 'accept']; m.press(*to); heads = lambda: [x for x in vals(m.list) if x.get('fold')]; left = lambda x: x.get('all') - x.get('n'); text = lambda: ' '.join(m.texts())
    assert len(heads()) == m.list.n() == 17 and m.picked() is heads()[0], (len(heads()), m.list.n())   # all closed; the full set has nothing to find
    assert [left(x) for x in heads()] == sorted(left(x) for x in heads()) and 'Open set' in m.texts() and 'Mark as found' not in m.texts() and 'Back to lists' in m.texts()
    h = m.picked(); n, all_ = int(h.get('n')), int(h.get('all')); assert f'Card set, {n} of {all_} found' in text() and f'{all_ - n} missing. The closest:' in text() and '100% needs any 15 of the 18 sets.' in text() and 'pawn' not in text()
    m.press('alt'); assert m.asking is None   # nobody ticks a whole set
    m.press('accept'); assert m.list.n() == 17 + all_ - n and 'Close set' in m.texts(); m.press('down'); c = m.picked(); assert not c.get('fold') and 'Mark as found' in m.texts() and h.get('name') in text() and 'Set: ' not in text()
    m.press('right', 'alt', 'accept'); assert h.get('n') == n + 1 and not m.picked().get('fold') and one(m.folds.get('head')(m.picked())) is h   # its count goes on, and the player stays in the set
    m.press('back'); assert m.picked() is h and m.list.n() == 17 and m.at == 'spot'; m.press('right'); assert h.get('open'); m.press('accept'); assert not h.get('open')
    m.press('down', 'extra'); s = m.picked(); assert not s.get('fold') and s is m.target and one(m.folds.get('head')(s)).get('open')   # the closest one opens its set
    m.press('show', 'show'); assert len(heads()) == 18 and sum(x.get('all') for x in heads()) == 480 and heads()[-1].get('name') == 'Backyard Wrestling'
    while not m.picked().get('fold'): m.press('up')
    m.press('back'); assert m.at == 'line'; m.press('extra'); assert m.at == 'spot' and not m.picked().get('fold') and m.picked() is m.target
    m.press('accept', 'down', 'down'); c = m.picked(); assert 'All cards' in m.texts(); m.press('sets'); assert m.set.get('card_sets') is False and not heads() and m.picked() is c and 'By set' in m.texts() and one(m.folds.get('set')(c)) in text() and 'Back to lists' in m.texts()
    m.press('sets'); assert m.picked() is c and one(m.folds.get('head')(c)).get('open') and m.at == 'spot'; m.press('back', 'back'); assert m.at == 'line'; m.press('sets'); assert not heads() and m.at == 'line'
    m = Menu(card_sets=False); m.press(*to); assert not heads() and m.list.n() == sum(1 for x in vals(m.lists.get('card').get('spots')) if not m.found.get(x.get('id'))) and 'Mark as found' in m.texts()   # as one list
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
def test_two_counts():   # green for 100%, gold for everything, and once if they are the same
    m = Menu(); m.press('tab_right', 'tab_right'); C = {k: tuple(v / 255 for v in x) for k, x in (('green', (95, 211, 138)), ('gold', (255, 206, 84)))}
    ink = lambda t: [tuple(a[4:7]) for n, a in m.ops if n == 'draw_text_px' and a[2] == t]; t = m.texts(); near = lambda a, b: all(abs(x - y) < 1e-6 for x, y in zip(a, b))
    assert near(ink('4/15')[0], C['green']) and near(ink('336/480')[0], C['gold']) and len(ink('3/8')) == 1 and len(ink('52%')) == 1 and '82%' in t and '55%' in t and 'Needed for 100%' in t and 'Completionist only' in t and 'Stunts by kind' in t, t
    m.press(*['down'] * 5); t = m.texts(); assert 'For 100%: 4 of 15 sets' in t and 'Completionist: 336 of 480 cards' in t
    m.press('up', 'up', 'up'); assert 'Not needed for 100%' in m.texts(); m.press('up', 'up', 'up'); assert 'Part of the 300 stunts for 100%' in m.texts(); m.press('up'); assert 'For 100%: $104k of $200k' in m.texts()
def test_home():
    m = Menu(); m.press(); t = m.texts(); assert '68.7%' in t and '55.1%' in t and 'All tabs' in t and not [x for x in t if 'hidden' in x]
    assert [x.get('page').get('name') for x in vals(vals(one(m.home.get('look')()))[0])] == ['Story & Tasks', 'Jobs', 'Activities', 'Discovery', 'Collectibles', 'Places']
    for col, which in ((2, 'green'), (3, 'gold')):
        c = vals(vals(one(m.home.get('look')()))[col - 1]); p = [x.get('part') for x in c]; assert len(c) == 5 and p == sorted(p, reverse=True) and p[0] < 1, p
    m.press('down', 'down', 'accept'); assert m.log[-1] == ('go', 'Activities', None) and m.page == 4 and m.at == 'line'
    m = Menu(); m.press('right', 'down'); o = one(m.home.get('picked')()); m.press('accept'); assert m.log[-1] == ('go', o.get('page').get('name'), o.get('line').get('name')) and m.open_line is None; m.press('down', 'up'); assert m.pages.get(m.page).get('lines').get(m.line) is o.get('line') and (m.cat.get('id') if m.cat else None) == o.get('line').get('cat')
    m = Menu(); m.press('left', 'up'); assert one(m.home.get('picked')()).get('page').get('name') == 'Places'; assert m.press('back') is False
    m = Menu(story=False); m.pages.set(1, m.pages.get(1)); m.missions.get('lines')(m.pages); m.press('down'); t = m.texts(); assert 'Without missions while they are hidden.' in t and [x for x in t if x.startswith('Story & Tasks is hidden')] and 'Story' not in t and 'Optional Tasks' not in t
def test_brake():
    m = Menu(teleport=True); m.device = 'pad'; m.press('tab_right', 'tab_right', 'down', 'down', 'accept'); m.press(); a = lambda x: [o[7] for n, o in m.ops if n == 'draw_text_px' and o[2] == x][0]; assert a('Teleport') == a('List on map') == 1
    m.rolling = True; m.tick(); m.frame(); assert a('Teleport') == a('List on map') == 0.45 and a('Set route') == 1
def test_other_languages():   # all pages stay on the top bar, all hints on the bottom one
    for l in ('de', 'es', 'pt', 'ro'):
        w = dict(re.findall(r'\["((?:[^"\\]|\\.)*)"\] = "((?:[^"\\]|\\.)*)"', (LIB / f'completionist_lang_{l}.luau').read_text(encoding='utf-8'))); m = Menu(lang=lambda t: w.get(t, t), teleport=True)
        for keys in ((), ('tab_right', 'tab_right'), ('down', 'down', 'down', 'accept'), ('back', 'down', 'accept'), ('sets',), ('back', 'back', *['down'] * 2, 'accept'), ('back', *['up'] * 6, 'accept', 'reveal')): m.press(*keys); m.inside()
        size = [a[3] for n, a in m.ops if n == 'draw_text_px' and a[2] == w.get('Tab: Settings', '') and a[8] == 1]; foot = [a[3] for n, a in m.ops if n == 'draw_text_px' and a[2] == w['Browse']]; print('     ', l, 'pages in size', size[0], 'hints in size', foot[0]); assert size[0] >= (19 if l == 'de' else 20) and foot[0] >= 16
def flamingos(m, got=67, says=70):   # a list whose two counts differ, at the end of the third page
    c = T(id='flamingo', name='Flamingos', spots=T([T(id=f'flamingo-{i}', name=f'Flamingo {i}', note='', dist=100.0 + i, x=1.0, y=2.0, z=3.0, nowhere=False) for i in range(125)]), found=got, total=125, live=T([1]), seen=says)
    for i, x in enumerate(vals(c.get('spots'))): x.set('cat', c); i < got and m.found.set(x.get('id'), True)
    m.lists.set('flamingo', c); p = vals(m.pages)[2].get('lines'); l = T(name='Flamingos', cat='flamingo', group=2, raw=says, pct='x', of=100, value='70/100', part=0.7, green=T(n=says, of=100, part=says / 100, known=True), gold=T(n=got, of=125, part=got / 125, known=True), hint='Shoot the pink ones with a black and white beak.')
    p.set(p.n() + 1, l); return p.n()
def test_how_it_is_counted():
    m = Menu(); n = flamingos(m); m.press('tab_right', 'tab_right', *['down'] * (n - 1)); t = m.texts(); m.inside()
    assert 'How this list is counted' in t and '70' in t and '67' in t and '3 ticks are missing' in t and 'Why' in t and 'What you can do' in t, t
    m.press('accept'); assert 'How this list is counted' not in m.texts(); m.press('back'); assert 'How this list is counted' in m.texts()
    m = Menu(); n = flamingos(m, 70); m.press('tab_right', 'tab_right', *['down'] * (n - 1)); assert 'Both counts match' in m.texts()
    for l in ('de', 'es', 'pt', 'ro'):
        w = dict(re.findall(r'\["((?:[^"\\]|\\.)*)"\] = "((?:[^"\\]|\\.)*)"', (LIB / f'completionist_lang_{l}.luau').read_text(encoding='utf-8'))); m = Menu(lang=lambda t: w.get(t, t)); n = flamingos(m); m.press('tab_right', 'tab_right', *['down'] * (n - 1)); m.inside(); assert w['How this list is counted'] in m.texts() and 'Why' not in m.texts(), l
def test_no_layer():
    m = Menu(); assert one(m.wide.get('on')()) is True; [m.tick() for _ in range(31)]; assert not one(m.wide.get('on')()); m.frame(); assert one(m.wide.get('on')()) is True
    m.set.set('wide', False); assert not one(m.wide.get('on')())
def jobs(m, cat, name, marks, at=1):   # gang operations or banks, in place of the watches
    data = (LIB / 'completionist_data.luau').read_text(encoding='utf-8').split('{ id = "%s"' % cat)[1].split('\n    } }')[0]; q = T(id=cat, name=name, spots=T(), needs=True)
    for i, (sid, n) in enumerate(re.findall(r'\{ "([^"]+)", [^"]+"([^"]+)" \}', data)): q.get('spots').set(i + 1, T(id=sid, name=n, cat=q, note='', key=1, dist=240.0 + i * 370, x=1.0, y=2.0, z=3.0, nowhere=False))
    m.lists.set(cat, q); m.marks.update(marks); m.pages.get(3).get('lines').get(3).set('cat', cat); m.pages.get(3).get('lines').get(3).set('name', name)
    for i, s in enumerate(vals(q.get('spots'))): m.needs.get('look')(s, T(['ganglocationcleared', 0.0, float(i), 1.0] if cat == 'gang' else ['robbed', float(i), 9.0, 1.0]), 0.0)
    m.press('tab_right', 'tab_right', 'down', 'down', 'accept', *['down'] * (at - 1))
GANG_MARKS = {(0x0e3a164e, 1, 0x1a4b1e08): 1, (0x6112a557, 1, 0x1a4b1e08): 0x15c91700, (0x0e3a164e, 6, 0x28c1baf5): 1, (0x6112a557, 6, 0x28c1baf5): 0x06986915, (0x0e3a164e, 6, 0x1a4b1e08): 1, (0x6112a557, 6, 0x1a4b1e08): 0x15c91700}
def test_jobs():
    m = Menu(); jobs(m, 'gang', 'Gang Operations', {}); t = m.texts(); assert 'Needed to complete' in t and "The mod can't see which of these you have already taken." in ' '.join(t) and 'Not taken' not in t and 'Also near this place' in t; m.inside()
    m = Menu(); jobs(m, 'gang', 'Gang Operations', GANG_MARKS, 2); t = m.texts(); i = next(k for k, s in enumerate(vals(m.list), 1) if s is m.picked()); assert any(x.endswith(' taken') and ' of ' in x for x in t); m.inside()
    for _ in range(38): m.press('down'); m.inside(); assert 'Needed to complete' in m.texts(), m.picked().get('name')
    m = Menu(); jobs(m, 'bank', 'Bank Jobs', {i: 0x80200 for i in range(0, 22, 3)}); t = m.texts(); assert '1 of 3 taken' in t and 'Vault' in t and t.count('Not taken') == 2 and not any('Robbery' in x for x in t), t
    for _ in range(21): m.press('down'); m.inside()
def show_pages():
    for name, a, kw in (('gang', ('gang', 'Gang Operations', GANG_MARKS, 2), {}), ('gang_plain', ('gang', 'Gang Operations', {}, 5), dict(theme_name='tide')), ('bank', ('bank', 'Bank Jobs', {i: 0x80200 for i in range(0, 22, 3)}), dict(theme_name='night'))): m = Menu(**kw); jobs(m, *a); m.frame(); m.page_html(name)
    OUT.mkdir(exist_ok=True); (OUT / 'completionist_art.png').write_bytes((LIB / 'completionist_art.png').read_bytes()); go = ['tab_right', 'tab_right']
    for name, keys, kw in (('home', ['down'], {}), ('home_hidden', ['right', 'down'], dict(story=False)), ('home_paper', [], dict(theme_name='paper')), ('lists_paper', go + ['down'] * 5, dict(theme_name='paper')), ('trophies', ['tab_left', 'tab_left', 'down'], {}), ('lists', go + ['down'] * 2, {}), ('watches', go + ['down'] * 2 + ['accept', 'right'], {}), ('vehicles', go + ['down'] * 4 + ['accept'] + ['down'] * 3, dict(teleport=True)), ('panel', go + ['down'] * 4 + ['accept', 'down', 'sets', 'down', 'right'], {}), ('cards', go + ['down'] * 5 + ['accept', 'down', 'accept', 'down', 'down'], dict(theme_name='tide')), ('sets', go + ['down'] * 5 + ['accept', 'show', 'show', 'down', 'down'], {}),
            ('missions', go + ['accept'], {}), ('playlists', go + ['down'] * 3 + ['accept', 'next'], dict(theme_name='paper')), ('settings', ['tab_left', 'down', 'down'], {}), ('binds', ['tab_left', 'right', 'down', 'accept'], {}), ('binds_pad', ['tab_left', 'right', 'accept'], dict(pad=1)), ('pad', go + ['down'] * 2 + ['accept'], dict(pad=1)), ('pad_ps', go + ['down'] * 3 + ['accept'], dict(pad=2)), ('gyms', go + ['down'] * 6 + ['accept', 'code', 'alt'], dict(theme_name='ember')), ('long', go + ['tab_right'] * 3 + ['down'] * 15, dict(theme_name='night'))):
        pad = kw.pop('pad', None); m = Menu(**kw); m.device = 'pad' if pad else 'keyboard'; m.ps = pad == 2; kw.get('story', True) or m.missions.get('lines')(m.pages); m.press(*keys); m.frame(); m.page_html(name)   # the first one only fades in
    for name, kw, l in (('count', {}, None), ('count_paper', dict(theme_name='paper'), 'de')):
        w = dict(re.findall(r'\["((?:[^"\\]|\\.)*)"\] = "((?:[^"\\]|\\.)*)"', (LIB / f'completionist_lang_{l}.luau').read_text(encoding='utf-8'))) if l else {}; m = Menu(lang=lambda t: w.get(t, t), **kw); n = flamingos(m); m.press('tab_right', 'tab_right', *['down'] * (n - 1)); m.frame(); m.page_html(name)
if __name__ == '__main__':
    if OUT: show_pages()
    else:
        import subprocess; names = [n for n, f in list(globals().items()) if n.startswith('test_') and callable(f)]   # all at the same time, six at once
        if one_test: globals()[one_test](); print('ok  ', one_test); sys.exit()
        from concurrent.futures import ThreadPoolExecutor
        with ThreadPoolExecutor(6) as pool: done = list(pool.map(lambda n: subprocess.run([sys.executable, '-X', 'utf8', '-I', __file__, '--test', n], capture_output=True, text=True, encoding='utf-8'), names))
        for n, r in zip(names, done): print(r.stdout.rstrip() if r.returncode == 0 else f'FAIL {n}' + chr(10) + r.stderr.strip()[-160:])
        sys.exit(any(r.returncode for r in done))
