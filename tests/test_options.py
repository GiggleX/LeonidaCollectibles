"""The settings in the wide menu: every one has its place, and what the keys do there. python -X utf8 -I tests/test_options.py [folder for pictures]"""
import re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent)); OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else None; sys.argv = sys.argv[:1]; sys.dont_write_bytecode = True
import test_wide as W
from test_wide import T, LIB, vals, one, load
SRC = (LIB / 'leonidacollectibles_options.luau').read_text(encoding='utf-8'); LANGS = ('de', 'es', 'pt', 'ro')
GROUPS = [[vals(g)[0], vals(g)[1], *[vals(q) for q in vals(g)[2:]]] for g in vals(load('leonidacollectibles_options').get('GROUPS'))]
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'tools')); import texts as TEXTS
words = lambda l: TEXTS.language(l)
def tr(l): w = words(l) if l != 'en' else {}; return lambda t: w.get(t.replace('"', '\\"'), t).replace('\\"', '"')
def at(group, **k): lang = k.pop('lang', 'en'); m = W.Menu(lang=tr(lang), **k); m.press('tab_left', *['down'] * group); return m   # the settings are the last page
about = lambda m: m.wide.get('model').get('options').get('about')
did = lambda m: [e for e in m.log if e[0] in ('set', 'action')]
def test_all_have_a_place():
    main = (LIB.parent / 'leonidacollectibles.luau').read_text(encoding='utf-8'); placed = [i for g in GROUPS for q in g[2:] for i in q[1:]]; assert len(set(placed)) == len(placed)
    ids = [c.get('id') for c in vals(W.settings())]; b = load('leonidacollectibles_binds'); keys = {i for i in ids if one(b.get('own')(i))}; assert set(ids) - keys - {i for i in ids if i.startswith('merge_')} == {i for i in placed if i[0] != '@'}, set(ids) - keys ^ {i for i in placed if i[0] != '@'}
    for i in placed: assert i[0] != '@' or f'name = "{i[1:]}"' in main or f'{{ "{i[1:]}", "' in main, i
    part = main[main.index('parts.colour_lines, parts.merge.lines = {}, {}'):main.index('parts.story_line =')]; made = set(re.findall(r'name = "([^"]+)"', part)) - {'Settings', 'Leonida Collectibles'}; assert made <= {i[1:] for i in placed}, made
def test_words():   # all there in every language
    say = {g[0] for g in GROUPS} | {q[0] for g in GROUPS for q in g[2:]} | set(re.findall(r'host\.L\("([^"]+)"\)|hint\(m\.\w+, "\w+", "([^"]+)"', SRC) and [a or b for a, b in re.findall(r'host\.L\("([^"]+)"\)|hint\(m\.\w+, "\w+", "([^"]+)"', SRC)])
    b = load('leonidacollectibles_binds'); say |= {r.get('note') for r in vals(b.get('rows')) if r.get('note')} | {'Any time', 'With the menu closed', 'On the map', 'In the menu', 'Set a new key', 'Where your subcategories are on the map.'}
    for l in LANGS: miss = [s for s in say if s not in words(l)]; assert set(miss) <= {'Map', 'Reset', 'Story', 'General'}, (l, miss)
def test_keys():
    m = at(0); t = m.texts(); assert 'General' in t and 'Look' in t and 'Theme' in t and m.wide.get('focus') == 'lists'; n = len(did(m)); m.press('down', 'up'); assert len(did(m)) == n
    m.press('right', 'down'); t = m.texts(); assert about(m).get('id') == 'theme' and 'CHOICES' in t and 'Default' in t and 'Paper' in t and m.wide.get('focus') == 'entries'; m.inside()
    m.press('left'); assert m.wide.get('focus') == 'lists'; m.press('left'); assert m.wide.get('focus') == 'cats'; m.press('right', 'right', 'accept'); assert about(m).get('pick') == 1 and not did(m)
    m.press('down', 'down'); assert about(m).get('pick') == 3 and not did(m); m.press('back'); assert about(m).get('pick') is None and not did(m) and m.set.get('theme') == 'vice'   # nothing changes by moving past it
    m.press('right', 'down', 'down', 'down', 'accept'); assert did(m) == [('set', 'theme', 'paper')] and about(m).get('pick') is None and about(m).get('now') == 4; m.press('back', 'back', 'back'); assert not m.open_
    m = at(1); m.press('right', 'accept'); assert did(m) == [('set', 'complete', False)]; m.press('accept'); assert did(m)[-1] == ('set', 'complete', True) and about(m).get('id') == 'complete'; m.press('right'); assert len(did(m)) == 2 and m.wide.get('focus') == 'entries'   # a switch
    m.press('down', 'down', 'down', 'down', 'accept'); assert about(m).get('id') == 'manual' and about(m).get('pick') == 1 and len(did(m)) == 2; m.press('down', 'accept'); assert did(m)[-1] == ('set', 'manual', True)   # two words are no switch
    m = at(6); m.press('right', 'down', 'accept'); assert did(m) == [('action', 'Report a Problem')] and 'How it works' in m.texts(); m.press('down', 'down', 'accept'); assert did(m)[-1] == ('action', 'Reset Settings'); m.press('down', 'accept'); assert len(did(m)) == 2
    m.press('tab_right', 'tab_left'); assert m.wide.get('focus') == 'lists'   # another page and back: on the groups again
def test_own_colour():   # a code of one's own: typed, or digit by digit
    def menu(now='pink', **k):
        m = at(3, **k); own = T([T(['pink', 'Pink']), T(['blue', 'Blue']), T(['hex', 'Own Colour', 'Type a colour code such as #FF8800, or set each digit with up and down.'])]); m.set.set('colour_a', now)
        m.pages.set(m.pages.n() + 1, T(name='Icon Colours', sub=True, lines=T([T(name='List A', icon='card', set=T(id='colour_a', list='a', start='pink', hint='The colour.', choices=own), value='')])))
        m.hosted.set('rgb', lambda n: one(m.hex.get('rgb')(n)) if str(n)[0] == '#' else {'pink': T([255, 133, 194, 1]), 'blue': T([84, 140, 255, 1])}.get(n)); m.hosted.set('set_to', lambda l, by, v=None: m.log.append(('set', v or by)))
        m.press('right', *['down'] * 4, 'accept', 'accept'); return m
    code = lambda m: one(m.hex.get('value')()); on = lambda m: m.hex.get('on') is True
    m = menu(); m.press('up'); assert not on(m); m.press('accept'); assert on(m) and code(m) == '#FF85C2' and did(m) == [] and 'Save' in m.texts() and [t for t in m.texts() if len(t) == 1 and t in '0123456789ABCDEF'][-6:] == list('FF85C2'), m.texts(); m.inside()
    page = m.page; m.type('1', 'E', 'F', '0', 'A', 'NUMPAD9'); assert code(m) == '#1EF0A9' and m.page == page and m.hex.get('at') == 6
    m.press('back'); m.type('8'); assert code(m) == '#1EF0A8'; m.press('back', 'back'); assert m.hex.get('at') == 5 or on(m); m.press('left', 'up'); assert on(m); was = code(m); m.press('tab_right', 'alt', 'extra'); assert on(m) and m.page == page and code(m) == was
    m.press('accept'); assert did(m) == [('set', was)] and not on(m) and m.wide.get('model').get('options').get('at') == 'rows'
    m = menu('#12ab00'); assert '#12ab00' in m.texts() and 'Own Colour  #12ab00' in m.texts(), m.texts(); m.press('accept'); assert code(m) == '#12AB00'; m.device = 'pad'; m.press('down', 'right', 'up', 'left', 'left'); assert code(m) == '#03AB00' and m.hex.get('at') == 6, code(m); m.press('back'); assert not on(m) and did(m) == [] and m.wide.get('focus') == 'entries'
    m = menu('#FFFFFF'); m.down.add('A'); m.press('accept'); m.hit.add('A'); m.tick(); m.hit.clear(); assert code(m) == '#FFFFFF'; m.down.clear(); m.tick(); m.type('A'); assert code(m) == '#AFFFFF'   # a key that was held as it opened
    m.wide.get('leave')(); assert not on(m); of, is_ = m.hex.get('of'), m.hex.get('is'); assert one(of(T([255.0, 0.0, 171.0]))) == '#FF00AB' and one(is_('#FF00AB')) and not any(one(is_(x)) for x in ('hex', '#FF00A', '#FF00AG', 'FF00ABC', None, 5)); assert m.hex.get('rgb')('#010203') is not None and one(m.hex.get('rgb')('#010203')) is one(m.hex.get('rgb')('#010203'))
def test_hex_is_no_other_choice():   # "hex" stands for the code field, so no other setting may have it
    for s in vals(W.settings()): assert 'hex' not in [c.get(1) for c in vals(s.get('choices'))], s.get('id')
def test_behind_a_line():
    m = at(3); m.pages.set(m.pages.n() + 1, T(name='Icon Colours', sub=True, lines=T([T(name=f'List {i}', icon='card', set=T(id=f'colour_{i}', list=f'l{i}', start='pink', hint='The colour.', choices=T([T([c, c.capitalize()]) for c in ('pink', 'blue', 'green', 'red', 'white', 'black', 'grey', 'teal', 'gold', 'lime', 'sand', 'rose', 'plum', 'mint')])), value='') for i in range(40)])))
    pass
    [m.set.set(f'colour_{i}', 'pink') for i in range(40)]; m.press('right', 'down', 'down', 'down', 'down'); assert about(m) is None; m.press('accept'); t = m.texts(); assert 'Icon Colours' in t and 'List 0' in t and about(m).get('group') == 'Icon Colours'; m.inside()
    for _ in range(25): m.press('down'); m.inside()
    assert 'List 25' in m.texts() and 'List 0' not in m.texts(); m.press('accept', 'up'); assert about(m).get('pick') == 14 and 'Mint' in m.texts(); m.inside(); m.press('accept'); assert did(m) == [('set', 'colour_25', 'mint')]
    m.press('back'); assert 'Subcategories Show In' in m.texts() and 'List 25' not in m.texts() and m.wide.get('model').get('options').get('rows').get(6).get('on') is True, m.texts(); m.press('left'); assert m.wide.get('focus') == 'lists'
    m = at(0); q = T(id='x-pages', name='Menu Categories', bare=True, spots=T(), one='Page'); m.lists.set('x-pages', q); [q.get('spots').set(i + 1, T(id=f'p{i}', name=f'Page {i}', cat=q, page=f'Page {i}', x=0, y=0, z=0, dist=0, nowhere=True)) for i in range(9)]
    m.press('right', *['down'] * 4); assert 'Page 0' not in m.texts(); m.press('accept'); t = m.texts(); assert m.cat is q and 'Page 0' in t and 'Move' in t; m.inside(); m.press('down', 'down'); assert m.spot == 3; n = len(m.log); m.press('right'); assert ('old', 'right') in m.log[n:]; m.press('accept'); assert ('old', 'accept') in m.log[n:]
def test_gone():   # Hint Area: no row any more, and a file that still has it is read as before
    m = at(0, hint=300); m.press('right'); seen = set()
    for g in range(7):
        m = at(g, hint=300); m.press('right')
        for _ in range(20): seen |= set(m.texts()); m.press('down')
    assert 'Clear the Map' in seen and 'Restore Last Selection' in seen and 'Hint Area' not in seen, sorted(seen)
def test_feet():   # what the settings offer is said in the game's units
    u = W.load('leonidacollectibles_units'); far = lambda d, r=None: one(u.get('far')(d, r)); text = lambda t: one(u.get('text')(t)); high = lambda n: (lambda v: v[0] % int(v[1]))(u.get('height')(n))
    assert [far(4.4), far(999.4), far(1000), far(2349), far(347, True), far(996, True)] == ['4 m', '999 m', '1.0 km', '2.3 km', '350 m', '1.0 km'] and text('300 m') == '300 m' and high(12) == '12 m above you'
    assert one(u.get('set')(False)) is True and one(u.get('set')(False)) is False
    assert [far(4.4), far(300), far(304.8), far(1609.344), far(100, True)] == ['14 ft', '984 ft', '0.2 mi', '1.0 mi', '330 ft'] and high(-10) == '33 ft below you', [far(4.4), far(300), far(304.8), far(1609.344), far(100, True), high(-10)]
    assert [text('300 m'), text('Within 500 m'), text('50 m'), text('Off'), text('1000 m')] == ['985 ft', 'Within 0.3 mi', '165 ft', 'Off', '0.6 mi'], [text('300 m'), text('Within 500 m'), text('50 m'), text('1000 m')]
def test_every_group_fits():
    n = 0
    for l in ('en', *LANGS):
        for theme in ('vice', 'paper') if l == 'en' else ('vice',):
            m = at(0, lang=l, theme_name=theme, teleport=True, missables=True)
            for g in range(7):
                m.device = 'pad' if g % 2 else 'keyboard'; m.press(); m.inside(); m.press('right')
                for _ in range(18 if g == 5 else 9): m.press('down'); m.inside(); n += 1; g != 5 and about(m) and (m.press('right'), m.inside(), m.wide.get('focus') and about(m) and about(m).get('pick') and m.press('left'))
                m.press('left'); m.wide.get('focus') == 'entries' and m.press('left'); m.press('down')
    m = at(0, w=1280, h=720); m.press('right'); m.inside(); m = at(0, w=3840, h=2160); m.press('right'); m.inside(); print('     ', n, 'rows looked at')
def test_nothing_cut():   # no name of a group or a setting ends in dots
    for l in ('en', *LANGS):
        m = at(0, lang=l, teleport=True)
        for g in range(7): m.press('right'); t = m.texts(); m.press('left', 'down'); assert not [w for w in t if w.endswith(('…', '..'))], (l, g, [w for w in t if w.endswith(('…', '..'))])
def test_keybinds():   # pick a row, press any key: it says so everywhere
    m = at(5); t = m.texts(); assert 'Open and close the menu' in t and 'Any time' in t and 'F3' in t; m.inside(); m.press('accept')
    def hit(*k, pad=False): s = m.pad_now if pad else m.keys_now; s.clear(); [m.tick() for _ in range(2)]; s.update(k); [m.tick() for _ in range(2)]; s.clear(); [m.tick() for _ in range(2)]; m.frame(); return m.texts()
    live = lambda i: m.binds.get('live').get(i); m.press('down', 'accept'); t = m.texts(); assert 'Press a key' in t and [x for x in t if x.startswith('Backspace or B')]; m.inside(); m.press('down'); assert m.binds.get('listen').get('on') is not None
    t = hit('F3'); assert m.set.get('near_key') == 'F3' and live('near_key') == 'off' and [x for x in t if x.startswith('Already used by')]; m.inside()
    m.press('accept'); t = hit('PAGEDOWN'); assert live('near_key') == 'PAGEDOWN' and 'Page Down' in t and not [x for x in t if 'Already' in x]; m.inside()
    m.press('up', 'accept'); t = hit('F7'); assert m.set.get('key') == 'F3' and 'Again: F7' in t; m.inside(); t = hit('F7'); assert m.set.get('key') == 'F7' and 'F7' in t
    m.press('right', 'accept'); assert 'Hold, then press' in m.texts(); m.inside(); m.pad_now.clear(); m.tick()
    for s in ({'LT'}, {'LT', 'X'}, set(), {'LT'}, {'LT', 'X'}, set()): m.pad_now.clear(); m.pad_now.update(s); [m.tick() for _ in range(2)]
    m.frame(); assert live('pad') == 'LT + X' and 'LT' in m.texts() and 'X' in m.texts(); m.inside(); m.press('back'); assert m.wide.get('focus') == 'lists' and 'Open and close the menu' in m.texts()
    b = m.binds; m.set.set('key', 'F12'); m.set.set('near_key', 'F12'); m.set.set('hover_key', 'F12'); b.get('refresh')(); assert [b.get('live').get(i) for i in ('key', 'near_key', 'hover_key')] == ['F12', 'off', 'off']
def test_all_binds():   # every action has a row, they scroll, and only what counts at the same time clashes
    m = at(5); m.press('right'); names = set(); b = m.binds
    for _ in range(int(one(b.get('count')()))): names |= set(m.texts()); m.inside(); m.press('down')
    want = [r.get('name') for r in vals(b.get('rows'))]; assert set(want[:-2]) <= names and want[-1] == 'Teleport' not in names, set(want) - names; m.set.set('teleport', True); m.press('up'); assert 'Teleport' in m.texts()
    live = lambda **k: ([m.set.set(i, v) for i, v in k.items()], b.get('refresh')(), {i: b.get('live').get(i) for i in k})[2]; assert all(b.get('live').get(i) == v for i, v in W.BINDS.items()) and b.get('live').get('icons_pad') == 'sticks'
    assert live(flip_pad='LS', icons_pad='sticks')['flip_pad'] == 'LS' and live(icons_pad='LS')['icons_pad'] == 'LS' and live(flip_pad='LS')['flip_pad'] == 'off' and live(icons_pad='sticks', flip_pad='LS')['flip_pad'] == 'LS'   # alone it is let go before, but not the same one twice
    x = live(flip_pad='X', tele_pad='X'); assert x == dict(flip_pad='X', tele_pad='X'), x; assert live(map_pad='X')['map_pad'] == 'X' and b.get('live').get('flip_pad') == b.get('live').get('tele_pad') == 'off'; live(map_pad=True)
    x = dict(flip_pad='X', tele_pad='X', card_code_pad='LS', icons_pad='sticks', card_code_key='C'); assert live(**x) == x; live(card_code_pad='RS')   # as it starts: none in the way of another
    def begin(**k): q = W.load('leonidacollectibles_binds'); l = T(); q.get('add')(l); s = T(); s.d.update({'key': 'F3', 'pad': 'down', 'icons_pad': 'sticks', **{x.get('id'): x.get('start') for x in vals(l)}, 'map_pad': True, 'mark_key': 'Y', **k}); q.get('use')(T(set=s, settings=l)); return s.get('flip_pad'), q.get('live').get('flip_pad'), one(q.get('text')('flip_pad'))
    assert begin(teleport=True) == ('X', 'X', 'X') and begin(teleport=True, map_pad='X', tele_pad='Y') == ('Y', 'Y', 'Y') and begin(map_pad='X') == ('Y', 'Y', 'Y')   # the next place came later: whoever has the mark on X gets the teleport's button for it, or a free one
    assert begin(map_pad='X', teleport=True, tele_pad='off')[1] == 'Y' and begin(map_pad='X', flip_pad='LS')[:2] == ('LS', 'LS') and begin(map_pad='LS')[:2] == ('X', 'X') and begin(flip_pad='off')[:2] == ('off', 'off')
    def before(**k): s = T(); s.d.update({x.get('id'): x.get('start') for x in vals(all_)}); s.d.update({'extra_pad': 'Y', **k}); b.get('make_sort')(s); return s.get('extra_pad'), s.get('sort_pad'), s.get('sort_key')   # settings from before Y sorted: what the player has chosen stays
    all_ = T(); b.get('add')(all_); assert before() == ('LS', 'Y', 'Y') and before(extra_pad='RT') == ('RT', 'Y', 'Y') and before(extra_pad='X', alt_pad='Y') == ('X', 'off', 'Y') and before(extra_key='Y')[2] == 'off' and before(sets_pad='LS')[0] == 'off' and before(sets_pad='LS', show_pad='RS')[0] == 'View'
    u = at(5); u.press('right'); say = lambda: ' '.join(u.texts()); assert 'take X, Y, LS, RS. LT, RT and the D-pad may not work' in say() and "may not work on the game's map" not in say()   # what the open map leaves for the mod
    for i, v, n in (('map_pad', 'LT', 'LT'), ('icons_pad', 'LS + Up', 'Up')): u = at(5, **{i: v}); u.press('right'); assert f"{n} may not work on the game's map" in say(), (i, say())
    read = lambda v: b.get('listen').get('read')('flip_pad', v, None); assert all((one(read(v)) is None) for v in ('Left', 'LT', 'RT')) and one(read('X')) == 'X'
    assert live(map_pad='LS')['map_pad'] == 'LS' and b.get('live').get('icons_pad') == 'off'; assert live(map_pad=False, icons_pad='LS')['icons_pad'] == 'LS'   # the menu's own LS is another time
    assert live(alt_pad='Y')['alt_pad'] == 'off' and live(alt_pad='X', code_pad='RS')['code_pad'] == 'off'; assert live(sets_key='J')['sets_key'] == 'J'; assert live(reveal_key='F')['reveal_key'] == 'off'; assert live(key='F12', hover_key='F12')['hover_key'] == 'off'
if __name__ == '__main__':
    if OUT:
        W.OUT = OUT
        for name, g, keys, k in (('set_general', 0, ['right', 'down'], {}), ('set_map', 3, ['right', 'down', 'accept', 'up'], {}), ('set_binds', 5, ['right', 'down', 'down', 'down'], {}), ('set_groups_de', 2, ['right', 'down'], dict(lang='de')), ('set_paper', 1, ['right'], dict(theme_name='paper')), ('set_help', 6, ['right'], {})):
            m = at(g, **k); m.device = 'pad' if name == 'set_paper' else 'keyboard'; m.press(*keys); m.page_html(name)
    else:
        bad = 0
        for n, f in list(globals().items()):
            if n.startswith('test_') and callable(f):
                try: f(); print('ok  ', n)
                except Exception as e: import traceback; bad = 1; print('FAIL', n); traceback.print_exc()
        sys.exit(bad)
