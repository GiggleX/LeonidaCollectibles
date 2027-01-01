"""The look of the cards on the map: every kind, in every language and theme, on several screens; how much they cost to draw.
usage: test_mapcard.py [folder for pictures, folder of the game's pictures]"""
import sys, itertools
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); ARGS = sys.argv[1:]; sys.argv = [sys.argv[0]] + ARGS
import test_wide as W
from test_wide import T, load, one, vals, Menu
from test_hover import World
LONG = 'On the roof of the old hotel by the beach. The ladder is on the east side of the building, behind the broken barbed wire, and the way up is only open at night. ' * 3
def kinds(L, extra=0): return [dict(name=n, icon=i, n=19.0 - k * 3 + extra) for k, (n, i) in enumerate([('Tops', 'clothes'), ('Pants', 'pants'), ('Dresses', 'dress'), ('Shoes', 'shoes'), ('Swimwear', 'swim'), ('Masks', 'mask')][:L])]
def info(name, have, all_, k=6, known=True, gap=False, names=()): return T(name=name, have=float(have), all=float(all_), known=known, gap=gap, kinds=T([T(g=float(i), **x) for i, x in enumerate(kinds(k))]), names=T([T(name=n, icon=i) for n, i in names]))
def D(**k): return k
def needs(rows, L):
    n = sum(r[2] is True for r in rows); known = all(r[2] is not None or r[3:] for r in rows); all_ = sum(not r[3:] or r[2] is True for r in rows)
    return T(rows=T([T(icon=i, name=L(a), kind='k', taken=t, unsure=bool(u)) for i, a, t, *u in rows]), done=known and n == all_ > 0, got=n if known else None, head=(L('%d of %d taken') % (n, all_) if known else L('%d things') % len(rows)) if rows else None, note=L('It isn\'t clear yet what the game wants from a store. To be safe, take the register and the safe, if there is one.') if not rows else None if known else L("The mod can't see which of these you have already taken."))
CASES = dict(
    windsor=D(name='Bourbon Windsor', cat='standout', list='Standout Vehicles', id='s-bourbon-windsor', note='A Windsor with armor.', how='auto', bars=('Standout Vehicles', None, (155, 280)), pic='512 288'),
    chino=D(name="Sal's Chino", cat='standout', list='Standout Vehicles', id='s-sals-chino', note='A tuned Chino.', how='auto', bars=('Standout Vehicles', None, (155, 280)), pic='512 288'),
    honky=D(name='Honky Tonk Mustang .357', cat='variant', list='Weapon Variants', id='k-1fff4d15', note='A revolver.', how='auto', bars=('Weapon Variants', None, (55, 121)), pic='512 288'),
    vault=D(name='Lombank - Downtown', cat='bank', list='Bank Jobs', note='Large bank with marked bills on site.; Robbery: Vault; Security: High; Take value: $135,000 - $205,000', how='auto', bars=('Bank Jobs', (5, 22), (5, 22)), needs=[('payday', 'Cash drawer', True), ('safe', 'Safe', False), ('bank', 'Vault', False)]),
    op=D(name='Vespucci Mansion', cat='gang', list='Gang Operations', note='Gang: San4San; Security: Low; Take value: $13,000; Key valuables: a watch', how='auto', bars=('Gang Operations', (5, 21), (5, 39)), needs=[('weapon', 'Kingpin Heathen', True), ('vehicle', 'Progen Royal Ruby Emerus', False), ('safe', 'Safe', False), ('safe', 'Safe', None, 1)]),
    op_new=D(name='Hog Stars Garage', cat='gang', list='Gang Operations', note='Gang: San4San; Security: Low; Take value: $13,000', how='auto', bars=('Gang Operations', (5, 21), (5, 39)), needs=[('vehicle', "Bravado Devil's Rope Gauntlet with a name that is far too long", None)] * 8),
    stickup=D(name='24/7', cat='stickup', list='Stick Ups', note='', how='auto', bars=('Stick Ups', (5, 21), (5, 39)), needs=[]),
    card=D(name='Femi-Nemesis (Gold)', cat='card', list='Trading Cards', note='On the roof: the ladder is on the east side of the building (broken barbed wire on the west side).', how='auto', bars=('ED Comics Universe', None, (30, 36)), pic='286 400'),
    vehicle=D(name="Raul's Tempesta", cat='standout', list='Standout Vehicles', note='Pegassi Tempesta stolen to order for Raul. Now fitted with custom mods and a hot new finish.', how='auto', bars=('Standout Vehicles', None, (155, 280)), pic='512 288'),
    hand=D(name='Flamingo 123', cat='flamingo', list='Flamingos', note='Behind the fence by the road.', bars=('Flamingos', (70, 100), (70, 125))),
    found=D(name='Flamingo 123', cat='flamingo', list='Flamingos', note='Behind the fence by the road.', bars=('Flamingos', (71, 100), (71, 125)), found=True),
    bank=D(name='Lombank - Downtown', cat='bank', list='Bank Jobs', note='Large bank with marked bills on site; Security: High; Take value: $135,000 - $205,000', how='auto', bars=('Bank Jobs', (5, 22), (5, 22))),
    gang=D(name='Vespucci Mansion', cat='gang', list='Gang Operations', note='Gang: San4San; Security: Low; Take value: $13,000; Key valuables: a watch', how='auto', bars=('Gang Operations', (5, 21), (5, 39))),
    safe=D(name='Safe at the back of the shop', cat='safe', list='Safes', note='Behind the counter.', how='auto', bars=('Safes', None, (30, 78)), code='4519, 9142, 6267, 8140, 2892, 7244, 5228, 1747'),
    safe_one=D(name='Safe', cat='safe', list='Safes', note='', how='auto', bars=('Safes', None, (30, 78)), code='4519'),
    store=D(name="Aline's Thrift Store", cat='clothes', list='Clothing Stores', shop=(info('Lucia', 41, 90), info('Jason', 12, 85, 5))),
    store_few=D(name="Aline's Thrift Store", cat='clothes', list='Clothing Stores', shop=(info('Lucia', 86, 90, 2, names=[('2Hype Boyz T-Shirt (White, Warning! Big Booty)', 'clothes'), ('Big Daddy Bass T-Shirt (White, Shake That Mutha)', 'clothes'), ('A', 'hat'), ('Donaudampfschifffahrtsgesellschaft', 'mask')]), info('Jason', 85, 85, 0))),
    store_new=D(name='Binco', cat='shoes', list='Shoe Stores', shop=(info('Lucia', 0, 90, known=False), info('Jason', 0, 85, gap=True))),
    store_done=D(name='Binco', cat='shoes', list='Shoe Stores', found=True, shop=(info('Lucia', 90, 90, 0), info('Jason', 0, 0, 0))),
    high=D(name='Flamingo 41', cat='flamingo', list='Flamingos', note='Behind the fence by the road.', bars=('Flamingos', (70, 100), (70, 125)), above='12 m above you'),
    long=D(name='The very long name of a place that nobody could have thought of when this was made, not even here', cat='gym', list='Collectibles', note=LONG, bars=('Things with a rather long name for a bar', (70, 100), (1000, 1250)), left='And something about what is left there, that is also a little too long for a single line of it.'))
class Card(World):
    def __init__(w, case, lang='en', theme='vice', size=(1920, 1080), pad=False, press=0, cursor=(0.0, 0.0), jump=False, names=None):
        w.names = {'map_pad': 'Y', 'tele_pad': 'X', 'key mark_key': 'Y', 'key tele_key': 'T', 'card_code_pad': 'LS', 'key card_code_key': 'C', **(names or {})}
        super().__init__(cursor=cursor); c = CASES[case]; m = w.m = Menu(theme); w.case = c; w.pad = pad; w.size = tuple(map(float, size)); m.device = 'pad' if pad else 'key'
        for n in ('draw_rect', 'draw_rect_gradient', 'draw_text_px', 'draw_image', 'push_clip_rect', 'pop_clip_rect', 'measure_text_px'): w.ui.set(n, m.vise.get('ui').get(n))
        words = W.TEXTS.language(lang) if lang != 'en' else None; L = lambda t: (words and words.get(t)) or t; w.L = L
        cat = T(id=c['cat'], name=c['list']); s = T(id=c.get('id', 'x-test'), note=c.get('note', ''), cat=cat, left=c.get('left'), code=c.get('code')); w.with_.set('revealed', T()); w.set.d.update(card_code_key='C', card_code_pad='LS'); w.calls = []
        if 'shop' in c: s.set('shop', True); w.with_.set('clothes', lambda s, who: c['shop'][who == 'J'])
        if 'pic' in c: World.cards['leonidacollectibles_pictures'].set(c.get('id', 'x-test'), (next((p.stem for p in Path(ARGS[1]).glob('*.jpg') if W.PIC and f'{p.stem} {c["pic"]}' in W.PIC.values()), 'none') if len(ARGS) > 1 else 'none') + ' ' + c['pic'])
        elif World.cards['leonidacollectibles_pictures'].get('x-test'): World.cards['leonidacollectibles_pictures'].set('x-test', None)
        w.pins.set(7, T(spot=s, cat=cat, name=c['name'], x=500.0, y=-300.0, words='w')); b = c.get('bars'); v = b and (b[1] if c.get('off') and b[1] else b[2]); f = lambda v=v, b=b: T(name=L(b[0]), text='%d/%d' % v, part=v[0] / v[1], gold=not (c.get('off') and b[1]), done=v[0] == v[1], enough=bool(b[1]) and not c.get('off') and b[1][0] == b[1][1] and v[0] < v[1])
        if c.get('found'): w.found.set('x-test', True)
        def tick(s, on): w.calls.append(on); w.found.set('x-test', True if on else None)
        w.set.set('mark_key', 'Y'); w.set.set('map_pad', True); s.d.update(x=1.0, y=2.0, z=3.0); w.with_.set('above', lambda s: c.get('above')); w.set.d.update(teleport=jump, tele_key='T', tele_pad='X'); wide = m.wide
        for k, v in dict(C=wide.get('colours'), icon=wide.get('icon'), facts=wide.get('facts'), infos=wide.get('infos'), tiles=wide.get('tiles'), wears=wide.get('wears'), pictures=wide.get('PICTURES'), capitals=str.upper, L=L, button=lambda x, y, h, k, i=None: one(wide.get('button')(w.names[i or 'map_pad'], x, y, h, k)), button_width=lambda h, i: one(wide.get('button_width')(w.names[i], h)), buttons_of=lambda v: T([]) if v in (None, False, 'off') else T(['Y' if v is True else v]), pad_down=lambda n: False, key_name=lambda i: w.names['key ' + i], where=lambda s: '743 m W', count=lambda s: b and f(), needs=lambda s: needs(c['needs'], L) if 'needs' in c else None, neutral=lambda i: c['note'] if i == 'x-test' and c.get('note') else None, mark=lambda s: c.get('how') or ('hand' if w.found.get('x-test') else None), tick=tick, colour=lambda i: T([255.0, 196.0, 60.0])).items(): w.with_.set(k, v)
        w.ops = []; w.go(0.05)
        for _ in range(press): w.key()
    def key(w): w.keys = {'Y'}; w.go(0.05); w.keys = set(); w.go(0.05)
    def go(w, sec=0.02):
        for _ in range(max(1, int(sec * 60))): w.clock += 1 / 60; w.m.ops = []; w.h.get('frame')(w.with_); assert not w.m.clip
        w.ops = w.m.ops; return w.texts(), w.ops
    def texts(w): return [a[2] for n, a in w.ops if n == 'draw_text_px']
    def check(w):   # all of it on the screen and inside the card, no text over the edge of its box
        sw, sh = w.size; k = sh / 1080; rects = [a for n, a in w.ops if n == 'draw_rect']; assert rects, 'no card'; x0, y0, ww = rects[0][:3]; hh = rects[1][1] + rects[1][3] - y0; rects = [[x0, y0, ww, hh]] + rects[2:]; rects = [r for r in rects if r[3] < hh - 40 * k and r[2] > 24 * k or r is rects[0]]
        assert x0 >= 0 and y0 >= 0 and x0 + ww <= sw + .5 and y0 + hh <= sh + .5, (x0, y0, ww, hh)
        for n, a in w.ops:
            if n == 'draw_rect': x, y, q, h = a[:4]
            elif n == 'draw_text_px':
                q = W.FONTS[int(a[8])].of(a[2], a[3]); x, y, h = a[0] - q * a[9] / 2, a[1], a[3] * 1.3
                box = [r for r in rects[1:] if r[0] <= a[0] <= r[0] + r[2] and r[1] <= y + h / 2 <= r[1] + r[3] and r[3] > 25 * k]
                for r in box: assert x >= r[0] - 1 and x + q <= r[0] + r[2] + 1 and y + h <= r[1] + r[3] + 2 * k, ('over its box', a[2], r)
            else: continue
            assert x >= x0 - .5 and y >= y0 - .5 and x + q <= x0 + ww + .5 and y + h <= y0 + hh + .5, ('outside', n, a[:4])
        return hh / k
    page_html = Menu.page_html
def test_teleport_beside():   # right of the tick, on the same line where it fits, never over the edge
    for lang in ('en', 'de', 'es', 'pt', 'ro'):
        for case in ('hand', 'found', 'bank'):
            for pad in (False, True):
                for names in ({}, {'key mark_key': 'Page Down', 'key tele_key': 'Caps Lock', 'map_pad': 'RT', 'tele_pad': 'View'}):
                    w = Card(case, lang, pad=pad, jump=True, names=names); w.check(); at = {a[2]: a for n, a in w.ops if n == 'draw_text_px'}; t = at.get(w.L('Hold: Teleport' if pad else 'Teleport')); assert t, (lang, case, pad, list(at)); mine = [a for x, a in at.items() if a is not t and abs(a[1] - t[1]) < 8]; assert all(a[0] < t[0] for a in mine)
                    if lang == 'en' and not names: assert mine
                    if not pad: assert w.names['key tele_key'] in at and (case == 'bank' or w.names['key mark_key'] in at)
    assert 'Teleport' not in Card('hand').texts()
def every_kind(part):
    n, top = 0, []
    for case in list(CASES)[part::5]:
        for lang, theme, size in [(l, 'vice', (1920, 1080)) for l in ('en', 'de', 'es', 'pt', 'ro')] + [('en', t, (2560, 1440)) for t in ('paper', 'tide')] + [('de', 'vice', s) for s in ((1280, 720), (3440, 1440), (3840, 2160))]:
            for pad, press in ((False, 0), (True, 1)): w = Card(case, lang, theme, size, pad, 0 if CASES[case].get('how') == 'auto' else press); high = w.check(); top.append((high, case, lang)); n += 1
    print(f'     {n} cards fit, the highest', *max(top)); assert max(top)[0] < 940, max(top)
for part in range(5): globals()[f'test_every_kind_{part}'] = lambda part=part: every_kind(part)
def test_words():
    t = Card('bank').texts(); assert {'SECURITY', 'High', 'TAKE VALUE', '$135,000 - $205,000', '5/22', 'Bank Jobs', ' · 743 m W', 'Hint'} <= set(t) and not any('Security:' in x or 'itself' in x for x in t), t; assert 'Mark as collected' not in t
    t = Card('gang').texts(); assert {'GANG', 'San4San', 'Low', 'TAKE VALUE', '$13,000', 'Info', 'No description available.'} <= set(t) and any('Key valuables: a watch.' in x for x in t) and not any('Gang:' in x for x in t), t
    t = Card('found').texts(); assert ' · collected · 743 m W' in t and 'Remove from Collected' in t; t = Card('card').texts(); assert 'ED Comics Universe' in t and '30/36' in t
    t = Card('vault').texts(); assert {'NEEDED TO COMPLETE', '1 of 3 taken', 'Cash drawer', 'Vault', 'High', 'Taken'} <= set(t) and t.count('Not taken') == 2 and not any('Robbery' in x for x in t), t
    t = Card('op').texts(); assert '1 of 3 taken' in t and 'Safe (?)' in t and not any('Key valuables' in x for x in t), t; t = Card('op_new').texts(); assert 'and 2 more' in t and 'Not taken' not in t and any(x.startswith("The mod can't see") for x in t); assert any('clear yet' in x for x in Card('stickup').texts())
def test_bar():   # one bar and number in the colour of the mode, full with a check
    t = Card('hand').texts(); assert '70/125' in t and '70/100' not in t; CASES['off'] = dict(CASES['hand'], off=True); CASES['full'] = dict(CASES['off'], bars=('Flamingos', (100, 100), (100, 125))); CASES['near_full'] = dict(CASES['hand'], bars=('Flamingos', (100, 100), (100, 125)))
    t = Card('off').texts(); assert '70/100' in t and '70/125' not in t; n = {}
    for c in ('off', 'full', 'near_full', 'hand'): w = Card(c); w.check(); n[c] = len([a for q, a in w.ops if q == 'draw_image' or q == 'draw_text_px'])
    assert n['full'] == n['off'] + 1 and n['near_full'] == n['hand'] + 1, n; [CASES.pop(c) for c in ('off', 'full', 'near_full')]
def test_store():
    t = Card('store').texts(); assert t.count('MISSING') == 2 == t.count('KIND') and {'41/90', '19', '16', '4'} <= set(t) and all(t.count(x) == 2 for x in ('Tops', 'Jackets', 'Swimwear', 'Jewelry', 'Other')) and 'DESCRIPTION' not in t, t   # always all eleven kinds
    t = Card('store_few').texts(); assert {'86/90', '85/85', 'Tops'} <= set(t) and not any(x.startswith('2Hype') for x in t), t; t = Card('store_new').texts(); assert 'Play as Lucia once' in t and '?/90' in t and 'Could not be read' in t
    t = Card('store_done').texts(); assert '90/90' in t and 'Nothing here' in t and ' · collected · 743 m W' in t and 'Mark as collected' not in t
def test_parts():   # what its parts do: names, pairs in two colours, what shops have; those that all say the same say it once
    w = Card('windsor'); t = w.texts(); assert t.count('No shop sells one for any car.') <= 2 and t.count('Strength') >= 3 and any(x.startswith('+') for x in t), t
    at = {a[2]: a for n, a in w.ops if n == 'draw_text_px'}; assert abs(at['Bulletproof tires'][1] - next(a[1] for n, a in w.ops if n == 'draw_text_px' and a[2] == '+1.0')) < 2, 'beside its name'; assert {'UNIQUE PARTS', 'Only for the looks:', 'speakers', 'Info'} <= set(t) and any(x.startswith("Don't replace: Bulletproof tires") for x in t), t
    w = Card('honky'); t = w.texts(); assert 'Muzzle device' in t and '+0.2' in t and '-0.1' in t and not any('Better:' in x for x in t), t; c = {a[2]: tuple(a[4:7]) for n, a in w.ops if n == 'draw_text_px'}; assert c['+0.2'] != c['-0.1']
def test_no_picture():   # as much room as with one, so all cards of a subcategory begin their texts at the same place
    CASES['bare'] = {k: v for k, v in CASES['card'].items() if k != 'pic'}; at = {c: next(a[1] for n, a in w.ops if n == 'draw_text_px' and a[2] == 'DESCRIPTION') - next(a[1] for n, a in w.ops if n == 'draw_text_px') for c in ('card', 'bare') for w in [Card(c)]}; assert abs(at['card'] - at['bare']) < 1, at
    t = Card('bare').texts(); assert 'No picture in the game' in t and 'No picture in the game' not in Card('card').texts() + Card('hand').texts(), t; CASES.pop('bare')
def test_ticking():   # with the key, and with the controller: its button is drawn once it was the last one pressed
    w = Card('hand'); assert 'Mark as collected' in w.texts() and 'Y' in w.texts(); w.key(); assert 'Press again: yes, I collected it' in w.texts() and not w.calls; w.key(); assert w.calls == [True] and 'Remove from Collected' in w.texts()
    w.key(); assert 'Press again: yes, take it away' in w.texts(); w.key(); assert w.calls == [True, False] and 'Mark as collected' in w.texts()
    w = Card('hand'); at = 0x140000000 + 0x9AB1D10; w.put(at, 'I', 0); w.go(); plain = len(w.ops)
    for on in (0x10, 0, 0x10, 0): w.put(at, 'I', on); w.go(0.1)
    assert w.calls == [True] and w.ops != plain and 'Remove from Collected' in w.texts(); w = Card('vehicle'); w.key(); w.key(); assert not w.calls
def test_quick():   # a card is made once, the last ones are kept, and none takes many pieces to draw
    for case in CASES: w = Card(case); n = w.h.get('made'); w.go(1); assert w.h.get('made') == n <= 2 and len(w.ops) < (204 if 'store' in case else 90), (case, len(w.ops), w.h.get('made'))
    w = Card('hand'); cat = T(id='gym', name='Gyms')
    for i in range(20, 32): w.pins.set(i, T(spot=T(id=f'y{i}', note='A', cat=cat), cat=cat, name=f'Place {i}', x=600.0, y=-300.0, words='w'))
    n = w.h.get('made'); [(w.put(w.sel, 'I', i), w.go()) for i in (20, 21, 7, 20, 21, 7) * 5]; assert w.h.get('made') == n + 2; [(w.put(w.sel, 'I', i), w.go()) for i in range(20, 32)]; assert w.h.get('made') == n + 12
    print('     pieces: ' + ', '.join(f'{c} {len(Card(c).ops)}' for c in CASES))
def test_small():   # no memory for a card: two lines, made once for each marker and state, and the keys still work
    w = Card('hand'); full = len(w.ops); w = Card('hand'); w.with_.set('room', lambda: False); w.put(w.sel, 'I', 20); w.go(); w.h.get('frame')(w.with_)
    w.put(w.mgr + 0x40D, 'B', 0); w.go(); w.put(w.mgr + 0x40D, 'B', 1); w.put(w.sel, 'I', 7); w.go(0.1); t = w.texts(); assert t == ['Flamingo 123', 'Flamingos'], t; w.check(); n = w.h.get('small'); w.go(1); assert w.h.get('small') == n and len(w.ops) < 9 < full
    w.key(); assert w.texts()[1] == 'Press again: yes, I collected it'; w.key(); assert w.calls == [True] and w.texts()[1] == 'Flamingos · collected'
def test_code():   # of a safe: hidden until its key is pressed, here or in the menu, and hidden again
    for lang, pad in (('en', False), ('de', True), ('ru', False)):
        for case in ('safe', 'safe_one'):
            w = Card(case, lang, pad=pad); t = ' '.join(w.texts()); w.check(); assert '4519' not in t and ('КОД' if lang == 'ru' else 'CODE') in t.upper() and 'The menu can' not in t, t
            w.keys = {'C'}; w.go(0.3); w.keys = set(); w.go(); t = ' '.join(w.texts()); w.check(); assert '4519' in t and ('1747' in t) is (case == 'safe') and w.with_.get('revealed').get('x-test') is True, t
            w.keys = {'C'}; w.go(); w.keys = set(); w.go(); assert '4519' not in ' '.join(w.texts()) and w.with_.get('revealed').get('x-test') is None; w.with_.get('revealed').set('x-test', True); w.go(); assert '4519' in ' '.join(w.texts())
    w = Card('hand'); w.keys = {'C'}; w.go(); assert w.with_.get('revealed').n() == 0 and not w.with_.get('revealed').d
def test_picture_late():   # no room for it until it is there, and then a new card
    w = Card('card'); assert any(n == 'draw_image' and 'none' in a[0] or n == 'draw_image' and 'art' not in a[0] for n, a in w.ops); w = Card('hand'); World.cards['leonidacollectibles_pictures'].set('x-test', 'late 512 288'); w.long.get('get')('picture', 'another'); real = w.ui.get('draw_image'); w.ui.set('draw_image', lambda *a: False if 'late' in a[0] else real(*a))
    w.h.get('frame'); w.put(w.mgr + 0x40D, 'B', 0); w.go(); w.put(w.mgr + 0x40D, 'B', 1); w.go(); a = w.check(); w.ui.set('draw_image', real); w.go(); b = w.check(); assert b >= a + 199, (a, b); World.cards['leonidacollectibles_pictures'].set('x-test', None)
if __name__ == '__main__':
    if ARGS:
        W.OUT = Path(ARGS[0]); W.PICS = ARGS[1]
        for name, cases in dict(map_cards=[(c, 'en', 'vice', c == 'hand', 0) for c in CASES] + [('hand', 'en', 'vice', True, 1)], map_cards_de=[(c, 'de', 'paper', True, 0) for c in CASES] + [('found', 'de', 'paper', False, 1)]).items():
            ops, x, y, low = [], 20, 20, 0
            col = [0, 0, 0, 0]
            for c in cases:
                w = Card(c[0], c[1], c[2], pad=c[3], press=c[4]); r = next(a for n, a in w.ops if n == 'draw_rect'); i = col.index(min(col)); dx, dy = 15 + i * 472 - r[0], 12 + col[i] - r[1]; col[i] += w.check() + 14
                for n, a in w.ops:
                    a = list(a); j = 1 if n == 'draw_image' else 0
                    if n != 'pop_clip_rect': a[j] += dx; a[j + 1] += dy
                    if not (n == 'draw_image' and a[3] <= 1): ops.append((n, a))
            w.ops = ops; w.size = (1920.0, 1080.0 if max(col) < 1060 else 1500.0); w.page_html(name)
        sys.exit()
    import subprocess, os; from concurrent.futures import ThreadPoolExecutor   # each test on its own, eight at once
    names = [n for n, f in list(globals().items()) if n.startswith('test_') and callable(f)]; one_ = os.environ.get('MAPCARD_TEST')
    if one_: globals()[one_](); print('ok  ', one_); sys.exit()
    with ThreadPoolExecutor(8) as pool: done = list(pool.map(lambda n: subprocess.run([sys.executable, '-X', 'utf8', '-I', __file__], capture_output=True, text=True, encoding='utf-8', env={**os.environ, 'MAPCARD_TEST': n}), names))
    for n, r in zip(names, done): print(r.stdout.rstrip() if r.returncode == 0 else f'FAIL {n}' + chr(10) + r.stderr.strip()[-900:])
    sys.exit(any(r.returncode for r in done))
