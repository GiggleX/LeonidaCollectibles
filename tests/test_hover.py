"""The hover card against a pretend game: made-up map objects in memory, laid out as Leonida-Map-Tracker describes them.
Shows our reading, picking and drawing are right, not that the game's memory looks like this.
usage: python -X utf8 -I tests/test_hover.py"""
import math, re, struct, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T, LuaError, show
LIB = HERE.parent / 'scripts/lib'
BASE = 0x140000000
def joaat(s):
    h = 0
    for c in s.lower().encode(): h = (h + c) & 0xFFFFFFFF; h = (h + (h << 10)) & 0xFFFFFFFF; h ^= h >> 6
    h = (h + (h << 3)) & 0xFFFFFFFF; h ^= h >> 11; return (h + (h << 15)) & 0xFFFFFFFF
class Pins(T):   # as leonidacollectibles_live, which is made of buffers
    def rows(s): return [v for v in s.d.values()]
    def get(s, k):
        if k == 'n': return len(s.d)
        if k == 'xy': return s
        if k == 'name': return lambda i: s.rows()[int(i) - 1].get('words') or None
        if k == 'who': return lambda i: [s.rows()[int(i) - 1].get('cat'), s.rows()[int(i) - 1].get('name')]
        if k == 'id': return lambda i: list(s.d)[int(i) - 1]
        if k == 'at': return lambda i: s.d.get(i)
        return super().get(k)
    def f32(s, o): return s.rows()[int(o) // 8].get('xy'[int(o) % 8 // 4])
class World:
    def __init__(w, cursor=(0.0, 0.0), aim=(500.0, -300.0), centre=(500.0, -300.0), size=(1920.0, 1080.0), made=None, build=True, tilt=0.0, selected=7, events=None):
        w.mem, w.clock, w.keys, w.drawn, w.logs, w.saved = {}, 0.0, set(), [], [], {}
        w.size, (vw, vh) = (1920.0, 1080.0), size; made = made or size
        mgr, hub, buckets, entry, node, view = 0x20000000, 0x21000000, 0x22000000, 0x23000000, 0x240002B0, 0x25000000; cam = node - 0x2B0
        w.mgr = mgr
        put = lambda at, f, *v: w.mem.update({at + i: b for i, b in enumerate(struct.pack('<' + f, *v))})
        w.put = put
        if build: put(BASE + 0x22DA8C0, '8B', 0x56, 0x48, 0x83, 0xEC, 0x30, 0x48, 0x89, 0xCE)
        put(BASE + 0xC1A840, '8B', 0x48, 0x8B, 0x05, 0x89, 0x03, 0xD8, 0x08, 0xC3); w.sel = 0x26000650; put(BASE + 0x999ABD0, 'Q', 0x26000000); put(w.sel, 'I', selected)
        put(BASE + 0x74FC260, 'Q', mgr); put(mgr + 0x40D, 'B', 1); put(mgr + 0x430, '2f', *aim)
        put(BASE + 0x7F00518, 'Q', hub); put(hub + 0x20, 'QI', buckets, 16); put(buckets + (0x23 % 16) * 8, 'Q', entry)
        put(entry, 'I', 0x13); put(entry + 0x28, 'Q', entry + 0x100); put(entry + 0x100, 'I', 0x23); put(entry + 0x108, 'Q', node)
        put(cam, 'Q', BASE + 0x6000000); put(cam + 0x148, 'I', 0x100); put(cam + 0x153, 'B', 1); put(cam + 0x155, 'B', 1); put(cam + 0x1C0, 'Q', view)
        put(cam + 0x300, '3f', *centre, 0.0); put(view + 0x1ABF4, 'B', 1); put(view + 0x19A44, '2f', vw, vh); put(view + 0x19A58, '2f', *cursor)
        # looking straight down: 0.5 px a metre, north up, in pixels of the size the map was made for
        one = [1.0 if i % 5 == 0 else 0.0 for i in range(16)]
        px = [0.5, 0, 0, 0, 0, -0.5, 0, 0, 0, -tilt, 1.0, 0, made[0] / 2 - centre[0] * 0.5, made[1] / 2 + centre[1] * 0.5, 0, 1.0]
        for at, m in ((0, px), (0x40, one), (0x80, one), (0x200, one)): put(view + 0x1A4E0 + at, '16f', *m)
        class Buf(bytes): pass
        def read(at, n):
            assert 1 <= n <= 4096, 'VISE reads 1 to 4096 bytes'
            at = int(at); b = bytes(w.mem.get(at + i, 0) for i in range(int(n))); return Buf(b) if any(at + i in w.mem for i in range(int(n))) else None
        U = lambda f: lambda b, o: struct.unpack_from('<' + f, b, int(o))[0]
        def pat(p): return p.replace('|(', r'\|(').replace('%-', r'\-').replace('%w', 'A-Za-z0-9').replace('[^A', '[^A').replace('%S', r'\S').replace('%s', r'\s').replace('%a', '[A-Za-z]')
        ui = T(viewport_size=lambda: list(w.size), measure_text_px=lambda t, s, b=0: len(t) * s * 0.5, draw_rect=lambda *a: w.drawn.append(('rect',) + a),
               draw_text_px=lambda *a: w.drawn.append(('text', a[2], a[0], a[1])), draw_image=lambda *a: (a[8] > 0.5 and w.loads and w.drawn.append(('image', a[0], a[3] / a[4])), w.loads)[1],
               push_clip_rect=lambda *a: None, pop_clip_rect=lambda: None)
        w.ui = ui; vise = T(ui=ui, log=lambda t: w.logs.append(t), memory=T(read=read), perf=T(now_ms=lambda: w.clock * 1000), joaat=joaat, input=T(is_down=lambda k: k in w.keys),
                 native=T(call=lambda n, s: hex(BASE)), storage=T(get=w.saved.get, set=w.saved.__setitem__)); vise.set('events', events)
        def tonumber(v): return (int(v, 16) if v.startswith('0x') else float(v)) if isinstance(v, str) else v
        def fmt(f, *a): return re.sub(r'%%', '%', f) % tuple(int(v) if c in 'dX' else v for v, c in zip(a, re.findall(r'%[\d.]*([a-zA-Z])', f)))
        def remove(t, i): v = t.get(i); n = t.n(); [t.set(j, t.get(j + 1)) for j in range(int(i), n + 1)]; return v
        st = T(format=fmt, sub=lambda s, i, j=None: s[int(i) - 1:None if j is None else int(j)], byte=lambda s, i=1: s.encode()[int(i) - 1] if int(i) <= len(s.encode()) else None, gmatch=lambda s, p: ([*x] if isinstance(x, tuple) else [x] for x in re.findall(pat(p), s)),
               match=lambda s, p: list(re.match(r'^(\S+) (\d+) (\d+)$', s).groups()), gsub=lambda s, p, r: [re.sub(pat(p), r, s), 1], find=lambda s, x, i=1, plain=None: (lambda n: [n + 1, n + len(x)] if n >= 0 else [None, None])(s.find(x, int(i) - 1)))
        import test_wide; st = test_wide.base()['string']; st.set('format', fmt)   # patterns as in Lua
        def pcall(f, *a):
            try: r = f(*a); return [True] + (r if isinstance(r, list) else [r])
            except LuaError as e: return [False, str(e)]
        g = dict(vise=vise, pcall=pcall, type=lambda v: 'nil' if v is None else 'string' if isinstance(v, str) else 'table' if isinstance(v, T) else 'number', tonumber=tonumber, tostring=show, string=st, buffer=T(readu8=U('B'), readu16=U('H'), readu32=U('I'), readi32=U('i'), readf32=lambda b, o: b.f32(o) if isinstance(b, Pins) else U('f')(b, o)),
                 math=T(floor=math.floor, sqrt=math.sqrt, abs=abs, min=min, max=max), table=T(insert=lambda t, v: t.set(t.n() + 1, v), clear=lambda t: t.d.clear(), remove=remove, concat=lambda t, j='': j.join(t.d[i + 1] for i in range(t.n()))),
                 ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)), pairs=lambda t: iter([[k, v] for k, v in list(t.d.items())]))
        def cards(n): return Lua(g).run((LIB / f'{n}.luau').read_text(encoding='utf-8').replace(' :: { [string]: string }', ''), n)[0]
        mine = {}; g['require'] = lambda n: (mine.get(n) or mine.setdefault(n, cards(n))) if n in ('leonidacollectibles_layer', 'leonidacollectibles_mapcard', 'leonidacollectibles_mapview', 'leonidacollectibles_texts') else w.cards.setdefault(n, None) or w.cards.__setitem__(n, cards(n)) or w.cards[n]
        w.pad = False; w.loads = True; g['require']('leonidacollectibles_pictures').set('f--6414-4039', 'one 640 320')
        w.h = Lua(g).run((LIB / 'leonidacollectibles_hover.luau').read_text(encoding='utf-8'), 'hover')[0]
        w.other = g['require']('leonidacollectibles_mapview') if events else None
        w.long = g['require']('leonidacollectibles_texts')
        w.set = T(hover=True, hover_key='H', map_pad=True); w.found = T(); cat = T(name='Flamingos')
        def pin(sid, x, y, name): s = T(id=sid, note='A note.'); return T(spot=s, cat=cat, name=name, x=x, y=y, words=name)
        w.pins = Pins(); w.pins.set(7, pin('f--6414-4039', 500.0, -300.0, 'Flamingo A')); w.pins.set(9, pin('nowhere', 1100.0, -100.0, 'Flamingo B'))
        w.held, w.which = set(), []
        w.with_ = T(set=w.set, found=w.found, pins=w.pins, L=lambda s: s, where=lambda s: '1.2 km N', vague=lambda s: False, C=lambda: T(**{n: T([200.0, 200.0, 200.0]) for n in 'side s1 s2 bar accent ink text soft gold green good loss'.split()}), icon=lambda *a: w.drawn.append(('icon', a[0])), button=lambda x, y, h, k, i=None: (w.drawn.append(('button',)), w.which.append(i), h)[2], buttons_of=lambda v: T([]) if v in (None, False, 'off') else T(['Y']) if v is True else T(['LS', 'RS']) if v == 'sticks' else T(v.split(' + ')), pad_down=lambda n: n in w.held, key_name=lambda i: {'PAGEUP': 'Page Up'}.get(w.set.get(i), w.set.get(i)), button_width=lambda h, i: h, pad=lambda: w.pad, quiet=lambda t: setattr(w, 'quiet', set(t.d)))
        w.view_ = g['require']('leonidacollectibles_mapview'); w.input_ = vise.get('input')
        w.h.get('find_game')()
    cards = {}
    def go(w, sec=0.3):
        for _ in range(max(1, int(sec * 60))): w.clock += 1 / 60; w.drawn = []; w.h.get('frame')(w.with_)
        return [d[1] for d in w.drawn if d[0] == 'text'], [d[1] for d in w.drawn if d[0] == 'image']
def test_controller_middle():
    t, i = World().go(); assert 'Flamingo A' in t and i == ['leonidacollectibles_game/one.jpg'], (t, i); assert 'Flamingos' in t and ' · 1.2 km N' in t
def test_pictures():   # its own shape; a card without one, or one that does not load, has no gap for it
    w = World(); high = lambda: (w.go(0.02), [d for d in w.drawn if d[0] == 'text'][0][3])[1]
    w.go(); a = high(); assert abs([d for d in w.drawn if d[0] == 'image'][0][2] - 2) < 0.01 and a > 0
    w.put(w.sel, 'I', 9); assert not w.go()[1]; w = World(); w.loads = False; t, i = w.go(3); assert 'Flamingo A' in t and not i and 'No picture' not in t
def test_follows_the_game():   # only what the game has selected, wherever the cursor is; gone when the game lets go
    w = World(selected=9); assert 'Flamingo B' in w.go()[0]; w.put(w.sel, 'I', 0); w.go(0.02); assert not w.drawn
    w.put(w.sel, 'I', 7); assert 'Flamingo A' in w.go(0.02)[0]; w.put(w.sel, 'I', 1234); w.go(0.02); assert not w.drawn, 'one of the game'
def test_box():   # the game's own box beside the icon: under the card for as long as it is there, whatever the cursor does
    def world(box, **k):
        w = World(**k); w.box = box; w.with_.set('split', T(on=lambda: True, frame=lambda b: None, goal_id=lambda: None, heard=lambda: None, missing=lambda: 0, name=lambda i: None, inside=lambda i: [None, 0], forced=lambda i: False, around=lambda *a: None, label=lambda: [w.box[0] / 1920, w.box[1] / 1080, w.box[2] / 1920, w.box[3] / 1080] if w.box else [w.box])); return w
    def panel(w): r = [d[1:5] for d in w.drawn if d[0] == 'rect' and d[3] > 200 and d[4] > 60]; return r[0] if r else None
    def over(w): b = w.box; return any(x <= b[0] and y <= b[1] and x + W >= b[2] and y + H >= b[3] for x, y, W, H in [d[1:5] for d in w.drawn if d[0] == 'rect' and (d[8] if len(d) > 8 else 1) > 0.9])
    w = world((990, 520, 1150, 560)); t, _ = w.go(0.02); assert 'Flamingo A' in t and over(w), (panel(w), w.box); a = panel(w); assert a[0] >= 976, a
    w.box = (930 - 160, 520, 930, 560); w.go(0.02); assert panel(w) == a, panel(w)   # the card stays on the right, wherever the game has its box: the add-on leaves its background out
    w.box = (990, 520, 1150, 560); w.go(0.02); assert panel(w) == a; w.put(w.sel, 'I', 0); t, _ = w.go(0.2); assert 'Flamingo A' in t and panel(w) == a and 'Flamingo A' in w.quiet   # the cursor has left, the box has not
    w.box = False; w.go(0.02); assert not w.drawn; w.box = (990, 520, 1150, 560); w.go(0.02); assert not w.drawn
    w.put(w.sel, 'I', 7); assert w.go(0.02)[0]; w.put(w.sel, 'I', 0); w.go(0.7); assert not w.drawn, 'never for good'
    w.put(w.sel, 'I', 7); w.go(); w.put(w.sel, 'I', 1234); w.go(0.02); assert not w.drawn, 'a marker of the game: its name shows'
    w = world(False); w.go(0.05); assert not w.drawn; w.box = (990, 520, 1150, 560); w.go(0.02); assert over(w)   # the card waits for the box a moment
    w = world(False); assert 'Flamingo A' in w.go(0.2)[0]; w = world((200, 200, 300, 240)); w.go(0.05); assert not w.drawn; assert 'Flamingo A' in w.go(0.1)[0]   # none comes, or it is still that of another icon
    w = world(None); assert 'Flamingo A' in w.go(0.02)[0]; w.put(w.sel, 'I', 0); assert 'Flamingo A' in w.go(0.1)[0]; w.go(0.2); assert not w.drawn   # nothing is known of it
    for b, side in (((1620, 520, 1770, 560), -1), ((1830, 520, 1910, 560), -1)):   # near the edge: under the card where the game has turned it round, and else the card stays on the screen and off the icon
        w = world(b, centre=(-1180.0, -300.0), aim=(-1180.0, -300.0)); assert w.go()[0]; q = panel(w); assert q[0] >= 7 and q[0] + q[2] <= 1784, q; assert over(w) == (b[2] < 1800)
    at = 0x25000000 + 0x19A58; w = World(cursor=(960.0, 540.0)); w.go(); q = panel(w); w.put(at, '2f', 990.0, 575.0); w.go(); assert panel(w) == q   # the cursor moves on the icon, the card doesn't
def test_real_code():   # the bytes of the running game lead to the markers this reads
    t = (LIB / 'leonidacollectibles_mapview.luau').read_text(encoding='utf-8'); m = re.search(r'MARKERS, MARKERS_CODE = (\w+), (\w+)', t); c = bytes(int(x, 16) for x in re.search(r'MARKERS_CHECK = \{ (.*?) \}', t)[1].split(', '))
    assert int(m[2], 16) + 7 + struct.unpack('<i', c[3:7])[0] == int(m[1], 16)
def test_keys_without_selection():   # H and J go on when the selected marker can not be read
    w = World(); w.h.set('sees', False); calls = []; w.with_.set('show', lambda on: (calls.append(on), True)[1]); w.set.set('icons', True); w.set.set('icons_key', 'J'); assert not w.go()[0]
    w.keys = {'H'}; assert w.go()[0] == ['Marker cards off']; w.keys = {'J'}; assert w.go()[0] == ['Markers off'] and calls == [False]
def test_names():   # blank near the cursor and where the card is, back with H off, J off and the map closed
    w = World(selected=0); w.go(); assert w.quiet == {'Flamingo A'} and not w.drawn; w.put(w.sel, 'I', 9); w.go(); assert w.quiet == {'Flamingo A', 'Flamingo B'}
    w.keys = {'H'}; w.go(); assert w.quiet == set(); w.keys = set(); w.go(); w.keys = {'H'}; w.go(); assert w.quiet; w.put(w.mgr + 0x40D, 'B', 0); w.go(); assert w.quiet == set()
def test_names_raised():   # up to 0.6 px a metre here: B 80 m up is 48 px above its place
    w = World(selected=0, cursor=(1262.0, 392.0), tilt=0.6); w.go(); assert w.quiet == {'Flamingo B'}
    w = World(selected=0, cursor=(1262.0, 850.0), tilt=0.6); w.go(); assert w.quiet == set()
def test_shared_place():
    w = World(); c = T(name='Animals', id='animal', areas=True); w.pins = Pins(); w.with_.set('pins', w.pins)
    for i, n in enumerate(('Fox', 'Deer', 'Owl')): w.pins.set(7 + i, T(spot=T(id='a-' + n), cat=c, name=n, x=500.0 + i, y=-300.0))
    t, _ = w.go(); assert any(x.startswith('Also here: ') for x in t), t
def test_circle():   # the marker in the middle of a circle: what it is for, and away with it once the map closes
    w = World(); w.set.d.update(mark_key='Y', teleport=True, tele_key='T', tele_pad='X'); w.with_.set('key_name', lambda i: w.set.get(i)); w.with_.set('mark', lambda s: 'hand'); done = []; w.with_.set('tick', lambda s, on: done.append(on)); p = w.pins.get(7); c = T(name='Animals', id='animal', areas=True); p.set('cat', c); p.get('spot').set('cat', c); p.set('circle', 'fox')
    tap = lambda k: (setattr(w, 'keys', {k}), w.go(), setattr(w, 'keys', set()), w.go()[0])[3]; line = lambda t, x: x in ' '.join(t); off = w.h.get('off')
    t = w.go()[0]; assert line(t, 'The circle shows where this animal lives.') and 'Remove the circle' in t and 'Teleport' not in t, t
    t = tap('T'); assert w.h.get('to') is None; t = tap('Y'); assert off.get('fox') is True and line(t, 'Removed when you close the map') and not done, t
    t = tap('Y'); assert off.get('fox') is None and 'Remove the circle' in t and not done, t
def test_ring():   # a circle around an entry whose marker is not the one in its middle: that of the subcategory, a combined one, one under the waypoint
    def world(ring, **k):
        w = World(**k); w.set.d.update(mark_key='Y', flip_key='N', flip_pad='X', teleport=True, tele_key='T', tele_pad='LS'); w.with_.set('key_name', lambda i: w.set.get(i)); w.with_.set('mark', lambda s: 'hand'); w.done = []; w.with_.set('tick', lambda s, on: w.done.append(s.get('id'))); w.asked = []
        def at(s, x, y): w.asked.append((s.get('id'), x, y)); return ring(s, x, y)
        w.with_.set('ring', at); w.with_.set('where', lambda s, x=None, y=None: f"{s.get('id')} at {x} {y}"); c = T(name='Animals', id='animal', areas=True); p = w.pins.get(7); p.set('id', 7); p.set('cat', c); p.get('spot').d.update(id='fox', name='Flamingo A', cat=c, areas=T([500.0, -300.0, 0.0, 200.0])); return w, c
    tap = lambda w, k: (setattr(w, 'keys', {k}), w.go(), setattr(w, 'keys', set()), w.go()[0])[3]; has = lambda t, x: x in ' '.join(t)
    w, c = world(lambda s, x, y: s.get('id')); off = w.h.get('off'); t = w.go()[0]; assert has(t, 'Remove the circle') and has(t, 'The circle shows where this animal lives.'), t
    t = tap(w, 'Y'); assert off.get('fox') is True and has(t, 'Removed when you close the map') and not w.done, t; t = tap(w, 'Y'); assert off.get('fox') is None and has(t, 'Remove the circle'), t
    w, c = world(lambda s, x, y: None); t = w.go()[0]; assert not has(t, 'ircle'), t; tap(w, 'Y'); assert w.h.get('off').n() == 0 and not w.h.get('off').d   # a location without a circle
    w, c = world(lambda s, x, y: s.get('id') if x == 900.0 else None); deer = T(id='deer', name='Deer', x=900.0, y=-300.0, z=0.0, cat=c, areas=T([900.0, -300.0, 0.0, 200.0]))   # combined: each entry by its own place
    w.with_.set('shared', lambda i: T([deer]) if i == 7 else None); w.with_.set('split', T(on=lambda: True, frame=lambda b: None, goal_id=lambda: None, heard=lambda: None, missing=lambda: 0, name=lambda i: None, inside=lambda i: [None, 0], forced=lambda i: False, around=lambda *a: None, place_of=lambda i, s: [1, 900.0, -300.0]))
    t = w.go()[0]; assert not has(t, 'circle') and has(t, 'fox at 500.0 -300.0'), t; t = tap(w, 'N'); assert 'Deer' in t and has(t, 'Remove the circle') and has(t, 'deer at 900.0 -300.0'), t
    t = tap(w, 'Y'); assert w.h.get('off').get('deer') is True and has(t, 'Removed when you close the map'), t
    at = 0x1C01; w, c = world(lambda s, x, y: s.get('id') if abs(x - 500) < 5 else None, selected=at)   # the waypoint lies on top
    store, rec, place = 0x30000000, 0x31000000, 0x32000000; w.put(BASE + 0x7BC6828, 'Q', store); w.put(store, 'QII', rec, 0x150, 3300); w.put(store + 0x30, 'Q', 1); r = rec + 0x150 * (at >> 8); w.put(r + 0x80, '208x'); w.put(r + 0x140, 'I', at); w.put(r + 0xD0, '2f', 500.5, -300.0); w.put(r + 0xB0, 'Q', place); w.put(place, 'Q', BASE + 0x66E0090)
    for goal in (7, None):   # on our marker, or only on the place of the entry
        w.with_.set('way', T(pick=lambda *a: None, turn=lambda *a: None, at=lambda x, y: T(spot=w.pins.get(7).get('spot'), x=500.0, y=-300.0))); w.with_.set('split', T(on=lambda: True, frame=lambda b: None, goal_id=lambda: goal, heard=lambda: None, missing=lambda: 0, name=lambda i: None, inside=lambda i: [None, 0], forced=lambda i: False, around=lambda *a: None))
        t = w.go()[0]; assert has(t, 'Remove the circle'), (goal, t); t = tap(w, 'Y'); assert w.h.get('off').get('fox') is True and has(t, 'Removed when you close the map'), (goal, t); tap(w, 'Y'); assert w.h.get('off').get('fox') is None
def test_set_hint():   # a trading card: not the set, but the rest
    f = lambda n: World().h.get('no_set')(n); f = f if not isinstance(f('x'), list) else lambda n: World().h.get('no_set')(n)[0]
    assert f('Set: Jack of Hearts. In a safe.') == 'In a safe.' and f('Set: Jack of Hearts.') == '' and f('Set: Jack of Hearts') == '', f('Set: Jack of Hearts')
def test_better_parts():   # what a standout has that shops don't, or not as good: a line each, before the parts that only look different
    def say(i):
        w = World(); s = w.pins.get(7); c = T(id='variant' if i in ('k-9da186b7', 'k-1fff4d15', 'k-38065d83') else 'standout', name='Standout Vehicles'); s.set('cat', c); s.get('spot').set('cat', c); s.get('spot').set('id', i); return re.sub(r'\s+', ' ', ' '.join(w.go()[0]).replace('|', ''))
    a = say('s-bourbon-windsor')
    assert a.index("Don't replace: Bulletproof tires, Bulletproof glass, Body armor, level 1 of 4. No shop sells one for any car.") < a.index('Bulletproof tires Strength +1.0 Bulletproof glass Strength ') < a.index('Body armor, level 1 of 4 Strength +0.25 No shop sells one for any car.') < a.index('Only for the looks: speakers Not sold in any shop. If you replace that, the look is gone.'), a
    a = say('s-sals-chino'); assert "Don't replace: Turbo." in a and 'Turbo Speed +1.07 Acceleration +1.49 Off-Road Handling +0.52 Best one from a shop: Speed +1.00, Acceleration +1.39, Off-Road Handling +0.45.' in a and 'Worse' not in a, a
    a = say('k-7bad172a'); assert 'If you replace it: Handling part.' in a and 'Better:' not in a and "Don't" not in a, a
    a = say('k-fdc63d86'); assert 'Roll cage Strength about +0.7 Shops sell none for this car, but' in a and 'eplace' not in a, a
    a = say('k-9da186b7'); assert 'Stock Accuracy -1.0 Handling +1.0 Best one from a shop: Accuracy -0.7, Handling +0.7.' in a and 'Better:' not in a and 'Only for the looks: finish Not sold in any shop.' in a and "Can't be modified." in a and 'eplace' not in a, a
    a = say('k-1fff4d15'); assert 'Muzzle device Accuracy +0.2 Handling -0.1 No gun store sells a part for this slot.' in a and 'eplace' not in a, a; a = say('k-38065d83'); assert 'uppressor' not in a, a
def test_next_place():   # a marker for several places: N or a short press of LS goes on, and everything is about the one that shows
    at = 0x140000000 + 0x9AB1D10; w = World(); w.pins.get(7).set('id', 7); s = lambda n: T(id='p-%d' % n, name='Place %d' % n, x=1.0 * n, y=2.0, z=3.0); more = [s(n) for n in (2, 3, 4)]
    w.set.d.update(flip_key='N', flip_pad='LS', mark_key='Y', teleport=True, tele_key='T', tele_pad='X', icons_pad='sticks'); w.found.set('p-3', True); done = []
    w.with_.set('shared', lambda i: T(more) if i == 7 else None); w.with_.set('mark', lambda s: 'hand'); w.with_.set('where', lambda s: 'at ' + s.get('id')); w.with_.set('key_name', lambda i: w.set.get(i))
    w.with_.set('buttons_of', lambda p: T({'sticks': ['LS', 'RS'], True: ['Y'], 'off': [], None: []}.get(p, [p]))); w.with_.set('tick', lambda s, on: (done.append((s.get('id'), on)), w.found.set(s.get('id'), on or None)))
    tap = lambda k: (setattr(w, 'keys', {k}), w.go(), setattr(w, 'keys', set()), w.go()[0])[3]; push = lambda bits, sec=0.2: (w.put(at, 'I', bits), w.go(sec), w.put(at, 'I', 0), w.go()[0])[3]
    has = lambda t, name, n: name in t and n in t and 'Next' in t
    t = w.go()[0]; assert has(t, 'Flamingo A', 'Entry 1 of 4') and 'N' in t and not any('Also here' in x for x in t), t
    t = tap('N'); assert has(t, 'Place 2', 'Entry 2 of 4') and any('at p-2' in x for x in t), t
    assert has(tap('N'), 'Place 4', 'Entry 3 of 4') and has(tap('N'), 'Place 3', 'Entry 4 of 4') and has(tap('N'), 'Flamingo A', 'Entry 1 of 4')   # the found one is the last, then from the start
    w.keys = {'N'}; w.go(2); w.keys = set(); assert has(w.go()[0], 'Place 2', 'Entry 2 of 4')   # held: one step
    tap('Y'); assert not done; t = tap('Y'); assert done == [('p-2', True)] and has(t, 'Place 4', 'Entry 3 of 4'), (done, t)   # ticked: on to one that is still to find
    tap('Y'); t = tap('N'); assert has(t, 'Place 3', 'Entry 4 of 4') and 'Press again: yes, I collected it' not in t; tap('N'); assert len(done) == 1   # going on takes the question back
    t = push(0x200); assert has(t, 'Place 2', 'Entry 2 of 4'), t
    push(0x200, 1.0); assert 'Place 2' in w.go()[0]; push(0x600); assert 'Place 2' in w.go()[0]   # a long press, or both sticks: something else
    w.set.set('icons', True); tap('N'); tap('T'); tap('T'); assert w.h.get('to') is more[2]   # the teleport too: Place 4
    w.found.set('f--6414-4039', True); tap('N'); tap('N'); tap('N'); tap('N'); tap('Y'); t = tap('Y'); assert done[-1] == ('p-4', True) and 'Place 4' in t, (done, t)   # nothing left to find: it stays
    w.put(w.mgr + 0x40D, 'B', 0); w.go(); w.found.d.clear(); w.found.set('f--6414-4039', True); w.put(w.mgr + 0x40D, 'B', 1); t = w.go()[0]; assert has(t, 'Place 2', 'Entry 1 of 4'), t   # those to find first
    w = World(); w.pins.get(7).set('id', 7); w.set.d.update(flip_key='N', flip_pad='LS'); w.with_.set('shared', lambda i: None); t = w.go()[0]; w.keys = {'N'}; u = w.go()[0]; assert t == u and 'Next location' not in t and not any('of' in x.split() for x in t), (t, u)   # an ordinary one: nothing
def test_code_button():   # LS alone shows the code once it is let go; LS + RS and a long press are something else
    at = 0x140000000 + 0x9AB1D10; w = World(); s = w.pins.get(7).get('spot'); s.set('code', '4519'); w.set.d.update(card_code_key='C', card_code_pad='LS', icons_pad='sticks', flip_pad='X'); R = T(); w.with_.set('revealed', R); w.with_.set('key_name', lambda i: w.set.get(i)); w.with_.set('button_width', lambda h, i: 30)
    w.with_.set('buttons_of', lambda p: T({'sticks': ['LS', 'RS'], True: ['Y'], 'off': [], None: []}.get(p, [p]))); push = lambda bits, sec=0.2: (w.put(at, 'I', bits), w.go(sec), w.put(at, 'I', 0), w.go()[0])[3]
    t = w.go()[0]; assert 'Hidden' in t and '4519' not in t and 'Show the code' in t, t; assert 'Hidden' in push(0x600) and 'Hidden' in push(0x200, 1.0) and 'Hidden' in push(0x80)
    t = push(0x200); assert '4519' in t and 'Hide the code' in t and R.get(s.get('id')) is True, t; assert 'Hidden' in push(0x200)
    w.put(w.mgr + 0x40D, 'B', 0); w.keys = {'C'}; w.go(); w.put(w.mgr + 0x40D, 'B', 1); assert 'Hidden' in w.go()[0]   # down when the map opens: nothing
def test_destination():   # A, Enter or a click on a marker of ours: what the card shows, and the place the marker stands on. No other button, no drag, nothing that was down when the map opened
    at = BASE + 0x9AB1D10; got = []; w = World(); w.pins.get(7).set('id', 7); w.set.d.update(flip_key='N', flip_pad='X'); w.with_.set('shared', lambda i: T([T(id='p-2', name='Place 2', x=1.0, y=2.0, z=3.0)]) if i == 7 else None)
    w.with_.set('buttons_of', lambda p: T([p] if isinstance(p, str) and p != 'off' else [])); turns = []; w.with_.set('way', T(pick=lambda i, s, first, x, y: got.append((i, s.get('id'), first.get('id'), x, y)), turn=lambda i, s, first, x, y, here: turns.append((i, s.get('id'), here)), at=lambda x, y: None))
    pad = lambda b, sec=0.2: (w.put(at, 'I', b), w.go(sec), w.put(at, 'I', 0), w.go()); key = lambda k, sec=0.1: (setattr(w, 'keys', {k}), w.go(sec), setattr(w, 'keys', set()), w.go())
    one, two = (7, 'f--6414-4039', 'f--6414-4039', 500.0, -300.0), (7, 'p-2', 'f--6414-4039', 500.0, -300.0); w.go()
    pad(0x40, 1.0); assert got == [one], got
    pad(0x80); assert 'Place 2' in w.go()[0]; assert turns == [(7, 'p-2', False)], turns; pad(0x20); pad(0x200); pad(0x1); assert got == [one]; pad(0x40); key(13); key(1); assert got == [one, two, two, two], got   # cycled to the second
    key(1, 1.0); assert len(got) == 4   # a drag
    w.put(w.sel, 'I', 0); w.go(); pad(0x40); key(1); assert len(got) == 4   # on nothing of ours
    w.put(w.sel, 'I', 7); w.put(w.mgr + 0x40D, 'B', 0); w.go(); w.put(at, 'I', 0x40); w.put(w.mgr + 0x40D, 'B', 1); w.go(); assert len(got) == 4; w.put(at, 'I', 0); w.go()
    w.set.set('hover', False); pad(0x40); assert got[4:] == [one], got   # without cards too
def test_other_buttons():   # Left, the start value, and LT, RT, View: from the game's own bits, for the next place. For anything else only once a press has proven them
    at = BASE + 0x9AB1D10; more = [T(id='p-2', name='Place 2', x=1.0, y=2.0, z=3.0)]
    for name, bit in (('Left', 0x8000), ('LT', 1), ('RT', 2), ('View', 0x100)):
        w = World(); w.pins.get(7).set('id', 7); w.set.d.update(flip_key='off', flip_pad=name); w.with_.set('shared', lambda i: T(more) if i == 7 else None); w.with_.set('buttons_of', lambda p: T([p] if p in ('Left', 'LT', 'RT', 'View') else [])); w.with_.set('pad_down', lambda n: False)
        push = lambda b: (w.put(at, 'I', b), w.go(0.2), w.put(at, 'I', 0), w.go()[0])[3]
        w.go(); assert 'Place 2' not in push(0x4); assert 'Place 2' not in push(bit | 0x200); assert 'Place 2' in push(bit), name
        assert any('buttons on the open map: %d' % bit in l for l in w.logs), w.logs
    w = World(); calls = []; w.set.d.update(map_pad='LT'); w.with_.set('buttons_of', lambda p: T([p] if p == 'LT' else [])); w.with_.set('pad_down', lambda n: False); w.with_.set('mark', lambda s: 'hand'); w.go(); w.put(at, 'I', 1); w.go(0.2); w.put(at, 'I', 0); assert 'Press again: yes, I collected it' not in w.go()[0]
def test_learn():   # one of them alone, a single bit, three ticks: proven, whatever was expected. Anything else says nothing
    w = World(); v = w.view_; at = BASE + 0x9AB1D10; got = []; down = set(); w.input_.set('pad_is_down', lambda n: n in down); tick = lambda n=1: [v.get('learn')(got.append) for _ in range(n)]
    tick(5); assert not got; down.add('DPAD_LEFT'); w.put(at, 'I', 0x8010); tick(5); w.put(at, 'I', 0x10); tick(5); w.put(at, 'I', 0); tick(5); assert not got
    w.put(at, 'I', 0x8000); tick(2); assert not got; tick(5); assert got == ['Left 32768'], got
    down.clear(); down.add('LT'); w.put(at, 'I', 0x4); tick(4); assert got[1:] == ['LT 4'] and v.get('bits').get('LT') == 4; down.add('RT'); w.put(at, 'I', 0x2); tick(5); assert len(got) == 2
def test_under_the_destination():   # its own marker lies on ours: the card of ours, or of the place alone, and going on tells so
    at = BASE + 0x9AB1D10; id = 0x1C01; w = World(selected=id); store, rec, place = 0x30000000, 0x31000000, 0x32000000; w.put(BASE + 0x7BC6828, 'Q', store); w.put(store, 'QII', rec, 0x150, 3300); w.put(store + 0x30, 'Q', 1); r = rec + 0x150 * (id >> 8)
    w.put(r + 0x80, '208x'); w.put(r + 0x140, 'I', id); w.put(r + 0xD0, '2f', 500.5, -300.0); w.put(r + 0xB0, 'Q', place); w.put(place, 'Q', BASE + 0x66E0090); turns = []; spot = T(id='p-9', name='Place 9', cat=w.pins.get(7).get('cat'), x=500.0, y=-300.0, z=3.0); here = [None]
    w.pins.get(7).set('id', 7); w.set.d.update(flip_key='N', flip_pad='X'); w.with_.set('shared', lambda i: T([T(id='p-2', name='Place 2', x=1.0, y=2.0, z=3.0)]) if i == 7 else None); goal = [7]
    w.with_.set('way', T(pick=lambda *a: None, turn=lambda i, s, first, x, y, h: turns.append((i, s.get('id'), h)), at=lambda x, y: here[0])); w.with_.set('split', T(on=lambda: True, frame=lambda b: None, goal_id=lambda: goal[0], heard=lambda: None, missing=lambda: 0, name=lambda i: None, inside=lambda i: [None, 0], forced=lambda i: False, around=lambda *a: None))
    t = w.go()[0]; assert 'Flamingo A' in t, t; w.keys = {'N'}; w.go(); w.keys = set(); assert 'Place 2' in w.go()[0] and turns == [(7, 'p-2', True)], turns
    goal[0] = None; w.drawn = []; w.go(); assert not w.drawn; here[0] = T(spot=spot, x=500.0, y=-300.0); t = w.go()[0]; assert 'Place 9' in t, t
def test_under_the_player():   # the player's own icon on ours, as in a shop
    def world(me=(501.0, -301.0), at=(501.0, -301.0), point=False, free=True, id=0x1C01):
        w = World(selected=id); store, rec, place = 0x30000000, 0x31000000, 0x32000000; w.put(BASE + 0x7BC6828, 'Q', store); w.put(store, 'QII', rec, 0x150, 3300); w.put(store + 0x30, 'Q', 1); r = rec + 0x150 * (id >> 8)
        w.put(r + 0x80, '208x'); w.put(r + 0x140, 'I', id); w.put(r + 0xD0, '2f', *at); w.put(r + 0xB0, 'Q', place); w.put(place, 'Q', BASE + (0x66E0090 if point else 0x66E0190))
        w.with_.set('me', lambda: [*me, free]); w.with_.set('show', lambda on: True); w.h.get('icons_on_tick')(w.with_); return w
    w = world(); assert 'Flamingo A' in w.go()[0]; assert any('7169' in l and 'on somebody' in l for l in w.logs), w.logs; w.put(w.sel, 'I', 9); assert 'Flamingo B' in w.go()[0]; w.put(w.sel, 'I', 0); w.go(0.02); assert not w.drawn
    for other in (dict(me=(520.0, -301.0), at=(520.0, -301.0)), dict(at=(510.0, -301.0)), dict(point=True), dict(free=False)): w = world(**other); w.go(); assert not w.drawn, other   # ours too far, not the player's, a place of the game, a mission
    w = world(); w.put(0x31000000 + 0x150 * 0x1C + 0x140, 'I', 5); w.go(); assert not w.drawn   # another marker has its place now
def test_one_button():   # X: a short press goes to the next place, held it asks for the teleport, and then any press says yes. Letting go after that is nothing
    at = BASE + 0x9AB1D10
    for flip, tele in (('X', 'X'), ('LS', 'X')):
        w = World(); w.pins.get(7).set('id', 7); w.pins.get(7).get('spot').d.update(x=1.0, y=2.0, z=3.0); two = T(id='p-2', name='Place 2', x=1.0, y=2.0, z=3.0)
        w.set.d.update(teleport=True, flip_key='off', tele_key='off', flip_pad=flip, tele_pad=tele, map_pad=False); w.with_.set('shared', lambda i: T([two]) if i == 7 else None); w.with_.set('mark', lambda s: 'auto'); w.with_.set('buttons_of', lambda p: T([p] if p in ('X', 'LS') else [])); w.with_.set('button_width', lambda h, i: 30)
        hold = lambda sec: (w.put(at, 'I', 0x80), w.go(sec), w.put(at, 'I', 0), w.go()[0])[3]; ask = 'Press again to teleport'
        t = w.go()[0]; t = hold(0.2); assert ('Place 2' in t) is (flip == 'X') and ask not in t, (flip, t); hold(0.2)
        t = hold(1.0); assert ask in t and w.h.get('to') is None and 'Flamingo A' in t, t; t = hold(0.2); assert w.h.get('to') is w.pins.get(7).get('spot') and 'Flamingo A' in t and 'Close the map: the teleport starts then' in t, t
        t = hold(1.0); assert w.h.get('to') is None and any('Hold: Teleport' in x for x in t), t; assert [l.split(', ')[-1] for l in w.logs if 'teleport on the map' in l] == ['asks', 'yes', 'taken back'], w.logs
        w.put(w.mgr + 0x40D, 'B', 0); w.put(at, 'I', 0x80); w.go(); w.put(w.mgr + 0x40D, 'B', 1); assert ask not in w.go(1.5)[0]   # down when the map opens: nothing
BOUND = dict(flip_key='Z', mark_key='K', tele_key='B', flip_pad='RS', map_pad='X', tele_pad='LS')
def bound(**more):   # a shared marker, with keys and buttons that are all not the first ones
    w = World(); w.pins.get(7).set('id', 7); w.pins.get(7).get('spot').d.update(x=1.0, y=2.0, z=3.0); w.set.d.update(teleport=True, **{**BOUND, **more}); w.with_.set('shared', lambda i: T([T(id='p-2', name='Place 2', x=1.0, y=2.0, z=3.0)]) if i == 7 else None); w.with_.set('mark', lambda s: 'hand')
    w.with_.set('buttons_of', lambda p: T([p] if p not in ('off', None) else [])); w.with_.set('button_width', lambda h, i: 30); w.with_.set('key_name', lambda i: 'key ' + w.set.get(i)); w.with_.set('button', lambda x, y, h, k, i=None: (w.drawn.append(('text', 'pad ' + str(w.set.get(i)))), 30.0)[1]); w.with_.set('any_key', lambda: 'W' in w.keys); return w
def test_changed_bindings():   # the card names what is set, on both devices, and follows a change at once; what it names is what works
    w = bound(); t = w.go()[0]; assert {'key Z', 'key K', 'key B'} <= set(t) and not any(x.startswith('pad ') for x in t), t
    w.pad = True; w = bound(); w.with_.set('pad', lambda: True); t = w.go()[0]; assert {'pad RS', 'pad X', 'pad LS'} <= set(t) and not any(x.startswith('key ') for x in t), t
    at = BASE + 0x9AB1D10; push = lambda b: (w.put(at, 'I', b), w.go(0.2), w.put(at, 'I', 0), w.go()[0])[3]; assert 'Entry 2 of 2' in push(0x400) and 'Press again: yes, I collected it' not in w.go()[0]; assert 'Press again: yes, I collected it' in push(0x80)
    w.put(w.mgr + 0x40D, 'B', 0); w.go(); w.set.d.update(flip_pad='View', map_pad='RS'); w.put(w.mgr + 0x40D, 'B', 1); t = w.go()[0]; assert {'pad View', 'pad RS', 'pad LS'} <= set(t) and 'pad X' not in t, t; assert 'Entry 2 of 2' in push(0x100)
def test_stick_and_mouse():   # the hints follow what moves, without a button: the left stick, or the mouse. A held key, a worn stick and the map itself don't count
    at = BASE + 0x9AB1D10; sticks = BASE + 0x9AB2178; cur = 0x25000000 + 0x19A58; pads = lambda t: 'pad RS' in t and 'key Z' not in t; keys = lambda t: 'key Z' in t and 'pad RS' not in t
    def play(w, sec, stick=None, mouse=None):   # each: what it is after so many seconds. mouse in pixels
        for i in range(int(sec * 60)):
            if stick: w.put(sticks, '4f', *stick(i / 60), 0.0, 0.0)
            if mouse: w.put(cur, '2f', *mouse(i / 60))
            t = w.go(1 / 60)[0]
        return t
    push = lambda s: (min(1.0, s * 5), 0.0); rest = lambda s: (0.0, 0.0); slide = lambda s: (960.0 + 200 * s, 540.0)
    w = bound(); w.with_.set('pad', lambda: True); assert pads(w.go()[0]); play(w, 0.2, rest, lambda s: (960.0, 540.0))
    for again in range(2):
        assert keys(play(w, 0.3, None, slide)) and keys(w.go(2)[0])           # the mouse, and it stays when it stops
        assert pads(play(w, 0.3, push)) and pads(w.go(3)[0])                  # the stick, with the cursor where the mouse left it, and held for long
        assert pads(play(w, 1, None, slide))                                  # while the stick is held, a moving cursor is its doing
        assert pads(play(w, 0.2, rest)); w.go(0.5)
    w.keys = {'W'}; assert keys(play(w, 0.5, push)); w.keys = set(); assert keys(play(w, 1, rest)) # a key that the launcher turns into a stick
    assert keys(play(w, 2, lambda s: (0.15 + 0.03 * math.sin(s * 9), -0.1)))  # a worn stick
    assert keys(play(w, 2, lambda s: (0.0, -0.3 if s > 0.1 else 0.0)))         # touched, not pushed
    assert pads(play(w, 0.3, lambda s: (0.0, -min(1.0, s * 5)))); play(w, 0.1, rest); w.go(0.5)
    w.put(cur, '2f', 1200.0, 300.0); assert pads(w.go(1)[0])                  # the game puts the cursor somewhere: once is no mouse
    for bad in (float('nan'), 1e9): w.put(sticks, '4f', bad, bad, 0, 0); assert pads(w.go(0.5)[0])
    w.put(sticks, '4f', 0, 0, 0, 0); w.keys = {'Z'}; assert keys(w.go()[0]); w.keys = set(); w.go(0.5); w.put(at, 'I', 0x200); w.go(0.1); w.put(at, 'I', 0); assert pads(w.go()[0])
    w = bound(); w.with_.set('pad', lambda: False)                             # the map flies to the player as it opens: as the menu knew it
    for i in range(60): w.put(w.mgr + 0x430, '2f', 500.0 + i, -300.0); t = w.go(1 / 60)[0]
    assert keys(t)
def test_closed(): w = World(); w.put(w.mgr + 0x40D, 'B', 0); w.go(); assert not w.drawn
def test_other_build(): w = World(build=False); w.go(); assert not w.drawn and any('not the game build' in l for l in w.logs)
def test_broken_pointers():
    for at in (BASE + 0x74FC260, BASE + 0x7F00518, BASE + 0x999ABD0):
        for v in (0, 3, 0x7FFFFFFF0000): w = World(); w.put(at, 'Q', v); w.go(); assert not w.drawn
def test_key():
    w = World(); w.go(); w.keys = {'H'}; t, _ = w.go(0.5); assert t == ['Marker cards off'] and w.h.get('dirty') is True and w.set.get('hover') is False, t
    w.keys = set(); w.go(2); assert not w.drawn; w.keys = {'H'}; w.go(0.1); w.keys = set(); assert 'Flamingo A' in w.go(0.5)[0]
def test_tick():   # Y asks, Y again ticks; off the icon is no; a held key is one press
    for start in (False, True):
        w = World(); calls = []; w.set.set('mark_key', 'Y'); w.with_.set('mark', lambda s: 'hand' if w.found.get(s.get('id')) else None)
        if start: w.found.set('f--6414-4039', True)
        def tick(s, on): calls.append((s.get('id'), on)); w.found.set(s.get('id'), True if on else None)
        w.with_.set('tick', tick); has = lambda x: any(x in y for y in w.go(0.02)[0]); assert has('Remove from Collected' if start else 'Mark as collected')
        w.keys = {'Y'}; w.go(1); assert has('Press again: yes') and not calls; w.keys = set(); w.go(1); assert has('Press again: yes')
        w.put(w.sel, 'I', 0); w.go(); w.put(w.sel, 'I', 7); assert not has('Press again: yes'); w.keys = {'Y'}; w.go(); w.keys = set(); w.go(); assert not calls and has('Press again: yes')
        w.keys = {'Y'}; w.go(1); assert calls == [('f--6414-4039', not start)], calls; assert has('Mark as collected' if start else 'Remove from Collected')
def pad_world(other=0):   # other: more buttons held at the same time
    w = World(); w.press = lambda on: w.put(BASE + 0x9AB1D10, 'I', other | (0x10 if on else 0)); w.press(0); return w
def test_pad():   # a short Y asks, the next ticks; a long one turns the cards off and on; down when the map opens is nothing
    for other in (0, 0x40, 0x2F):
        w = pad_world(other); calls = []; w.with_.set('mark', lambda s: None); w.with_.set('tick', lambda s, on: calls.append(on)); has = lambda x: any(x in y for y in w.go(0.02)[0]); assert has('Mark as collected')
        w.press(1); w.go(0.2); w.press(0); assert has('Press again: yes') and not calls; w.press(1); w.go(0.2); w.press(0); w.go(0.02); assert calls == [True], calls
        w.press(1); w.go(1.5); assert w.set.get('hover') is False; w.press(0); w.go(3); assert not w.drawn and w.set.get('hover') is False and calls == [True]
        w.press(1); w.go(1); w.press(0); assert w.set.get('hover') is True and 'Flamingo A' in w.go(2)[0]
        w.put(w.mgr + 0x40D, 'B', 0); w.press(1); w.go(); w.put(w.mgr + 0x40D, 'B', 1); w.go(1); w.press(0); w.go(); assert w.set.get('hover') is True and calls == [True]
        w.set.set('map_pad', False); w.press(1); w.go(1); assert w.set.get('hover') is True
def test_device():   # the controller's button or the key: by what was used last, also while the map is open, both ways
    w = pad_world(); keys = set(); w.with_.set('any_key', lambda: bool(keys)); w.with_.set('mark', lambda s: 'hand'); w.set.set('mark_key', 'Y'); at = BASE + 0x9AB1D10
    def now(sec=0.05): w.go(sec); return ('button',) in w.drawn
    assert not now(); w.put(at, 'I', 0x1000); assert now(); w.put(at, 'I', 0); assert now(2)     # any button, and it stays
    keys.add('W'); assert not now(); w.put(at, 'I', 0x1000); assert not now(); keys.clear(); w.put(at, 'I', 0); assert not now(0.1) and not now(2)   # a key that also reaches the game as a button
    w.put(at, 'I', 0x40); assert now(); w.put(w.mgr + 0x40D, 'B', 0); w.go(); w.put(w.mgr + 0x40D, 'B', 1); assert not now()   # opened again: what the mod saw in the game
    w.put(w.mgr + 0x40D, 'B', 0); w.go(); w.pad = True; w.put(w.mgr + 0x40D, 'B', 1); assert now(); keys.add('A'); assert not now()
def test_own_keys():   # any key, and any button: what the card says, and what works
    w = pad_world(); calls = []; w.with_.set('mark', lambda s: None); w.with_.set('tick', lambda s, on: calls.append(on)); w.set.set('mark_key', 'PAGEUP'); w.set.set('map_pad', 'LT'); w.go(0.05); w.held = {'LT'}; w.go(0.2); w.held = set(); assert 'Press again: yes, I collected it' in w.go()[0]; w.held = {'LT'}; w.go(0.2); w.held = set(); w.go(); assert calls == [True] and 'map_pad' in w.which
    w.keys = {'PAGEUP'}; w.go(); w.keys = set(); assert 'Page Up' in w.go()[0]
def test_teleport():   # only while it is on, twice, and only once the map is closed
    w = World(); [w.pins.get(i).get('spot').d.update(x=1.0, y=2.0, z=3.0) for i in (7, 9)]; w.with_.set('mark', lambda s: 'auto'); w.set.set('tele_key', 'T'); w.set.set('tele_pad', 'X'); w.set.set('map_pad', True); tap = lambda k: (setattr(w, 'keys', {k}), w.go(), setattr(w, 'keys', set()), w.go()[0])[3]
    assert 'Teleport' not in w.go()[0]; assert 'Teleport' not in tap('T') and w.h.get('to') is None
    w.set.set('teleport', True); w.put(w.sel, 'I', 0); w.go(); w.put(w.mgr + 0x40D, 'B', 0); w.go(); w.put(w.mgr + 0x40D, 'B', 1); w.put(w.sel, 'I', 7); t = w.go()[0]; assert 'Teleport' in t and 'T' in t and not any('itself' in x for x in t), t
    t = tap('T'); assert 'Press again to teleport' in t and w.h.get('to') is None; w.put(w.sel, 'I', 9); w.go(); w.put(w.sel, 'I', 7); assert 'Teleport' in w.go()[0]   # off the icon: no
    tap('T'); t = tap('T'); s = w.h.get('to'); assert s is w.pins.get(7).get('spot') and 'Close the map: the teleport starts then' in t and w.h.get('open') is True; tap('T'); assert w.h.get('to') is None
    tap('T'); tap('T'); w.put(w.mgr + 0x40D, 'B', 0); w.go(); assert w.h.get('to') is s and w.h.get('open') is False; w.h.set('to', None)
    w.put(w.mgr + 0x40D, 'B', 1); s.set('nowhere', True); w.go(); assert 'Teleport' not in w.go()[0] and 'Press again' not in str(tap('T'))
def test_pad_missing(): w = World(); assert 'Flamingo A' in w.go()[0]
def test_tick_auto():
    w = World(); w.set.set('mark_key', 'Y'); w.with_.set('mark', lambda s: 'auto'); w.with_.set('tick', None); assert not any('itself' in t for t in w.go()[0])   # its list says it, not the card
    w.keys = {'Y'}; w.go(); w.keys = set(); w.go(); w.keys = {'Y'}; w.go(); w.put(w.sel, 'I', 0); w.go()
def test_tick_no_card():   # held or pressed without a card: nothing waits
    w = World(selected=0); w.set.set('mark_key', 'Y'); w.with_.set('mark', lambda s: None); w.keys = {'Y'}; w.go(); w.put(w.sel, 'I', 7); t = w.go()[0]; assert 'Y' in t and 'Mark as collected' in t
def test_icons():   # J on the open map; the minimap has them again when the map closes
    for takes in (True, False):
        w = World(); calls = []; w.with_.set('show', lambda on: (calls.append(on), takes)[1]); w.set.set('icons', True); w.set.set('icons_key', 'J'); w.go(); assert not calls
        w.keys = {'J'}; t, i = w.go(0.5); assert w.set.get('icons') is False and calls == [False] and w.h.get('dirty') is True, calls
        assert t == ['Markers off' + ('' if takes else ' once you close the map')] + ([] if takes else t[1:]) and bool(i) is not takes, (takes, t, i)
        w.keys = set(); w.go(2); w.put(w.mgr + 0x40D, 'B', 0); w.go(); assert calls == ([False, True] if takes else [False]), calls
        if not takes: w.h.get('icons_on_tick')(w.with_); assert calls == [False, False]; continue
        w.put(w.mgr + 0x40D, 'B', 1); w.go(); assert calls[2:] == [False]; w.keys = {'J'}; w.go(0.5); assert calls[3:] == [True] and w.set.get('icons') is True; assert 'Flamingo A' in w.go(2)[0]
def test_icons_by_controller():   # both sticks at once, once a press; one alone and the ones held as the map opens do nothing
    w = World(); w.with_.set('show', lambda on: True); w.set.set('icons', True); w.set.set('map_pad', True); w.set.set('icons_pad', 'sticks'); at = 0x140000000 + 0x9AB1D10; w.put(at, 'I', 0x600); w.go(0.5); assert w.set.get('icons') is True
    for on in (0, 0x200, 0x400, 0): w.put(at, 'I', on); w.go(0.1); assert w.set.get('icons') is True
    w.put(at, 'I', 0x200); w.go(); w.put(at, 'I', 0x600); w.go(1); assert w.set.get('icons') is False and w.h.get('dirty') is True; w.put(at, 'I', 0); w.go(); w.put(at, 'I', 0x600); w.go(); assert w.set.get('icons') is True
    w.set.set('icons_pad', 'off'); w.put(at, 'I', 0); w.go(); w.put(at, 'I', 0x600); w.go(); assert w.set.get('icons') is True
def test_by_the_small_script():   # leonidacollectibles_map reads, this one only listens: the same card, and it reads for itself once that one is gone
    ears = {}; w = World(events=T(on=lambda n, f: ears.setdefault(n, []).append(f), emit=lambda n, v=None: [f(v) for f in ears.get(n, [])]))
    w.clock = 9.0   # nobody answers for the long texts: they are read here
    v = w.other; v.get('find_game')(); ears['leonidacollectibles_map_here'][0](True); reads = []
    step = lambda: v.get('frame')(1920.0, 1080.0, lambda i, x: (reads.append(i), ears[v.get('events').get(i)][0](x)))
    step(); assert len(reads) == 20 and 'Flamingo A' in w.go()[0]; n = len(reads); step(); assert len(reads) == n, 'only what changed'
    w.put(w.sel, 'I', 9); assert 'Flamingo A' in w.go()[0]; step(); assert 'Flamingo B' in w.go()[0]; w.put(w.mgr + 0x40D, 'B', 0); step(); assert not w.go()[0]
    w.put(w.mgr + 0x40D, 'B', 1); ears['leonidacollectibles_map_here'][0](False); assert 'Flamingo B' in w.go()[0]
def test_off_reminder():   # icons off since last time: said once each time the map opens, until J
    w = World(); w.with_.set('show', lambda on: True); w.set.set('icons', False); w.set.set('icons_key', 'J'); t, i = w.go(2); assert t == ['Markers are off. Press J to show them'] and not i
    w.go(5); assert not w.drawn; w.put(w.mgr + 0x40D, 'B', 0); w.go(); w.put(w.mgr + 0x40D, 'B', 1); assert w.go()[0]; w.keys = {'J'}; assert 'Markers on' in w.go(0.1)[0]; assert 'Flamingo A' in w.go(3)[0]
    w = World(); w.set.set('icons', True); w.set.set('icons_key', 'J'); assert not any('off' in x for x in w.go()[0])
def test_found(): w = World(); w.found.set('f--6414-4039', True); assert any(' · collected' in t for t in w.go()[0])
def test_on_screen():
    for c in ((3.0, 3.0), (1917.0, 1077.0), (1917.0, 3.0)):
        w = World(cursor=c); p = w.pins.get(7); p.set('x', 500 + (c[0] - 960) * 2); p.set('y', -300 - (c[1] - 540) * 2); w.go(); r = next(d for d in w.drawn if d[0] == 'rect'); assert r[1] >= 0 and r[2] >= 0 and r[1] + r[3] <= 1920 and r[2] + r[4] <= 1080, r
if __name__ == '__main__':
    bad = 0
    for n, f in list(globals().items()):
        if n.startswith('test_'):
            try: f(); print('ok  ', n)
            except Exception as e: bad += 1; print('FAIL', n, type(e).__name__, str(e)[:400])
    sys.exit(bad > 0)
