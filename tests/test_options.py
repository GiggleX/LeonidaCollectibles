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
def at(group, **k): lang = k.pop('lang', 'en'); m = W.Menu(lang=tr(lang), **k); m.press('tab_left', *['down'] * group); m.pages.set(m.pages.n() + 1, T(name='Keybinds', sub=True, lines=T([T(name='Reset Keybinds', action='reset_keys', hint='What it does.')]))); m.tick(); m.frame(); return m   # the settings are the last page
about = lambda m: m.wide.get('model').get('options').get('about')
did = lambda m: [e for e in m.log if e[0] in ('set', 'action')]
def test_all_have_a_place():
    main = (LIB.parent / 'leonidacollectibles.luau').read_text(encoding='utf-8'); placed = [i for g in GROUPS for q in g[2:] for i in q[1:]]; assert len(set(placed)) == len(placed)
    ids = [c.get('id') for c in vals(W.settings())]; b = load('leonidacollectibles_binds'); keys = {i for i in ids if one(b.get('own')(i))}; assert set(ids) - keys - {i for i in ids if i.startswith('merge_')} == {i for i in placed if i[0] != '@' and i != 'goal'} | {'complete', 'hide_extras'}, set(ids) - keys ^ {i for i in placed if i[0] != '@'}
    for i in placed: assert i[0] != '@' or f'name = "{i[1:]}"' in main or f'{{ "{i[1:]}", "' in main, i
    part = main[main.index('parts.colour_lines, parts.merge.lines = {}, {}'):main.index('parts.story_line =')]; made = set(re.findall(r'name = "([^"]+)"', part)) - {'Settings', 'Reset Keybinds', 'Reset Icon Colors'}; assert made <= {i[1:] for i in placed}, made
def test_words():   # all there in every language
    say = {g[0] for g in GROUPS} | {q[0] for g in GROUPS for q in g[2:]} | set(re.findall(r'host\.L\("([^"]+)"\)|hint\(m\.\w+, "\w+", "([^"]+)"', SRC) and [a or b for a, b in re.findall(r'host\.L\("([^"]+)"\)|hint\(m\.\w+, "\w+", "([^"]+)"', SRC)])
    b = load('leonidacollectibles_binds'); say |= {r.get('note') for r in vals(b.get('rows')) if r.get('note')} | {'Any time', 'With the menu closed', 'On the map', 'In the menu', 'Set a new key', 'Where your subcategories are on the map.'}
    for l in LANGS: miss = [s for s in say if s not in words(l)]; assert set(miss) <= {'Map', 'Reset', 'Story', 'General'}, (l, miss)
def test_keys():
    m = at(0); t = m.texts(); assert 'Menu' in t and 'Look' in ' '.join(t) and 'Theme' in t and m.wide.get('focus') == 'lists'; n = len(did(m)); m.press('down', 'up'); assert len(did(m)) == n
    m.press('right', 'down'); t = m.texts(); assert about(m).get('id') == 'theme' and 'CHOICES' in t and 'DESCRIPTION' in t and 'Menu · Look' in t and 'Default' in t and 'Paper' in t and m.wide.get('focus') == 'entries'; m.inside()
    m.press('left'); assert m.wide.get('focus') == 'lists'; m.press('left'); assert m.wide.get('focus') == 'cats'; m.press('right', 'right', 'accept'); assert about(m).get('pick') == 1 and not did(m)
    m.press('down', 'down'); assert about(m).get('pick') == 3 and not did(m); m.press('back'); assert about(m).get('pick') is None and not did(m) and m.set.get('theme') == 'vice'   # nothing changes by moving past it
    m.press('right', 'down', 'down', 'down', 'accept'); assert did(m) == [('set', 'theme', 'paper')] and about(m).get('pick') is None and about(m).get('now') == 4; m.press('back', 'back', 'back'); assert not m.open_
    m = at(1); m.press('right', 'down', 'accept'); assert did(m) == [('set', 'meteorites', True)] and 'Turn off' in m.texts(); m.press('accept'); assert did(m)[-1] == ('set', 'meteorites', False) and about(m).get('id') == 'meteorites' and 'Turn on' in m.texts(); m.press('right'); assert len(did(m)) == 2 and m.wide.get('focus') == 'entries'   # a switch
    m.press('down', 'down', 'accept'); assert about(m).get('id') == 'manual' and about(m).get('pick') == 1 and len(did(m)) == 2; m.press('down', 'accept'); assert did(m)[-1] == ('set', 'manual', True)   # two words are no switch
    m = at(7); m.press('right', 'down', 'down', 'accept'); assert did(m) == [('action', 'Report a Problem')] and 'How it works' in m.texts() and 'Write' in m.texts(); m.press('up', 'up', 'up', 'accept'); assert did(m)[-1] == ('action', 'Reset Settings'); m.press('down', 'accept'); assert len(did(m)) == 2
    m.press('tab_right', 'tab_left'); assert m.wide.get('focus') == 'lists'   # another page and back: on the groups again
hows = lambda m: {r.get('name'): r.get('how') for r in vals(m.wide.get('model').get('options').get('rows')) if r.get('name')}
def test_right_opens_what_has_an_arrow():   # and only what opens something has one
    want = {'Menu Guide': 'plain', 'Setup': 'arrow', 'Report a Problem': 'verb', 'Update Notice': 'on', 'Check for Updates': 'verb', 'Leonida Collectibles': 'plain', 'Fluxer': 'verb', 'Based on Save Garage': 'plain', 'Based on CompletionistVI': 'plain', 'Reset Settings': 'verb'}
    m = at(7); m.press('right'); assert hows(m) == want, hows(m)
    for n in want: m.press('right'); assert did(m) == ([('action', 'Setup')] if list(want).index(n) >= 1 else []) and m.wide.get('model').get('options').get('at') == 'rows', (n, did(m)); m.press('down')
    for g in (0, 1, 2, 3, 4, 5):   # right leads somewhere exactly where there is an arrow: behind a value, and on a page
        m = at(g, teleport=True); m.press('right'); rows = [r.get('name') for r in vals(m.wide.get('model').get('options').get('rows')) if r.get('name')]
        for n, name in enumerate(rows):
            m = at(g, teleport=True); m.press('right', *['down'] * n); how = hows(m)[name]; was = (m.cat, tuple(m.texts())); m.press('right'); at_ = m.wide.get('model').get('options').get('at'); moved = at_ == 'choices' or how == 'arrow' and (m.cat, tuple(m.texts())) != was
            assert not did(m) and (at_ == 'choices') == (how == 'value') and (moved or how not in ('value', 'arrow') or not m.lists.get('x-pages')), (g, name, how, at_)
def test_goal():   # one row over the two stored settings
    now = lambda m: (m.set.get('complete'), m.set.get('hide_extras')); first = lambda m: about(m).get('now')
    def menu(**k): m = at(1, **k); m.hosted.set('all', lambda: m.set.get('complete') is not False); m.press('right'); assert about(m).get('id') == 'goal'; return m
    for k, n in (((True, False), 1), ((True, True), 1), ((False, False), 2), ((False, True), 3)):
        m = menu(complete=k[0], hide_extras=k[1]); assert first(m) == n and now(m) == k
        for to, want in ((1, (True, k[1])), (2, (False, False)), (3, (False, True))):
            m = menu(complete=k[0], hide_extras=k[1]); m.press('right'); [m.press('down') for _ in range((to - n) % 3)]; m.press('accept'); assert now(m) == want and first(m) == to, (k, to, now(m))
def test_changed():   # a mark on what is not as at the start, and one key that puts only that back
    row = lambda m, n: next(r for r in vals(m.wide.get('model').get('options').get('rows')) if r.get('name') == n)
    m = at(3, reach=100); m.press('right'); assert row(m, 'Nearby on Minimap').get('changed') is True and not row(m, 'Map Rows').get('changed') and 'Back to default' not in m.texts(); m.press('extra'); assert did(m) == []
    m.press(*['down'] * 7); t = m.texts(); assert about(m).get('id') == 'reach' and 'Back to default' in t and 'Changed' in t; m.inside(); m.press('extra'); assert did(m) == [('set', 'reach', 300)] and 'Changed' not in m.texts() and 'Back to default' not in m.texts()
def test_needs():   # what does nothing now says why, and can still be changed
    row = lambda m, n: next(r for r in vals(m.wide.get('model').get('options').get('rows')) if r.get('name') == n); say = lambda m: ' '.join(m.texts())
    m = at(3, reach=0); m.press('right', 'up'); assert about(m).get('id') == 'say' and row(m, 'Nearby Messages').get('dim') and 'Needs Nearby on Minimap.' in say(m); m.inside(); m.press('accept'); assert did(m) == [('set', 'say', True)]
    m = at(3); m.press('right', 'up'); assert not row(m, 'Nearby Messages').get('dim') and 'Needs' not in say(m)
    for k, a, b in ((dict(missables=False, warn=3), True, True), (dict(missables=True, warn=0), False, True), (dict(missables=True, warn=3), False, False)): m = at(2, **k); m.press('right'); assert bool(row(m, 'Warning').get('dim')) == a and bool(row(m, 'Warning Style').get('dim')) == b, k
    m = at(4); m.press('right', 'up'); assert about(m).get('id') == 'limit' and 'Hint' in m.texts() and 'a crash is possible' in say(m); m.inside()   # the warning did not get lost
def test_colors():   # in the order of the menu, under its categories
    m = at(4); ids = ['watch', 'playlist', 'mission', 'zzz']; line = lambda i: T(name=i, icon=i, set=T(id='colour_' + i, list=i, start='pink', hint='The color.', choices=T([T(['pink', 'Pink']), T(['blue', 'Blue'])])), value='')
    [m.set.set('colour_' + i, 'pink') for i in ids]; m.pages.set(m.pages.n() + 1, T(name='Icon Colors', sub=True, lines=T([line(i) for i in ids] + [T(name='Reset Icon Colors', action='reset_colors', hint='What it does.')])))
    m.press('right', 'right'); rows = [r.get('name') or '#' + r.get('head') for r in vals(m.wide.get('model').get('options').get('rows'))]; assert rows == ['#Story & Tasks', 'mission', 'watch', 'playlist', '#Other', 'zzz', '#Reset', 'Reset Icon Colors'], rows; m.inside()
    m.press('up'); m.inside(); m.press('right'); assert did(m) == []; m.press('accept'); assert did(m) == [('action', 'Reset Icon Colors')]; m.press('left'); assert 'Combine Distance' in m.texts()
def test_check_for_updates():   # what it found stands in the details of its row
    for state in ('Looking for a newer version...', "Couldn't check for updates. Try again later.", 'You have the newest version.', 'Version 1.10.10 is out: run update.bat.'):
        m = at(7); next(l for p in vals(m.pages) for l in vals(p.get('lines')) if l.get('name') == 'Check for Updates').set('state', state); m.press('right', *['down'] * 4); t = ' '.join(m.texts()); assert state in t and 'Info' in t, t; m.inside(); m.press('accept'); assert did(m) == [('action', 'Check for Updates')]
def test_reset_binds():
    m = at(6); m.press('right', 'up'); t = m.texts(); assert 'Reset Keybinds' in t and t.count('Reset') >= 2, t; m.inside(); m.press('right'); assert did(m) == []; m.press('accept'); assert did(m) == [('action', 'Reset Keybinds')]; m.press('left'); assert m.wide.get('focus') == 'lists'
def test_own_colour():   # a code of one's own: typed, or digit by digit
    def menu(now='pink', **k):
        m = at(4, **k); own = T([T(['pink', 'Pink']), T(['blue', 'Blue']), T(['hex', 'Own Color', 'Type a color code such as #FF8800, or set each digit with up and down.'])]); m.set.set('colour_a', now)
        m.pages.set(m.pages.n() + 1, T(name='Icon Colors', sub=True, lines=T([T(name='List A', icon='card', set=T(id='colour_a', list='a', start='pink', hint='The colour.', choices=own), value='')])))
        m.hosted.set('rgb', lambda n: one(m.hex.get('rgb')(n)) if str(n)[0] == '#' else {'pink': T([255, 133, 194, 1]), 'blue': T([84, 140, 255, 1])}.get(n)); m.hosted.set('set_to', lambda l, by, v=None: m.log.append(('set', v or by)))
        m.press('right', 'accept', 'accept'); return m
    code = lambda m: one(m.hex.get('value')()); on = lambda m: m.hex.get('on') is True
    m = menu(); m.press('up'); assert not on(m); m.press('accept'); assert on(m) and code(m) == '#FF85C2' and did(m) == [] and 'Save' in m.texts() and [t for t in m.texts() if len(t) == 1 and t in '0123456789ABCDEF'][-6:] == list('FF85C2'), m.texts(); m.inside()
    page = m.page; m.type('1', 'E', 'F', '0', 'A', 'NUMPAD9'); assert code(m) == '#1EF0A9' and m.page == page and m.hex.get('at') == 6
    m.press('back'); m.type('8'); assert code(m) == '#1EF0A8'; m.press('back', 'back'); assert m.hex.get('at') == 5 or on(m); m.press('left', 'up'); assert on(m); was = code(m); m.press('tab_right', 'alt', 'extra'); assert on(m) and m.page == page and code(m) == was
    m.press('accept'); assert did(m) == [('set', was)] and not on(m) and m.wide.get('model').get('options').get('at') == 'rows'
    m = menu('#12ab00'); assert '#12ab00' in m.texts() and 'Own Color  #12ab00' in m.texts(), m.texts(); m.press('accept'); assert code(m) == '#12AB00'; m.device = 'pad'; m.press('down', 'right', 'up', 'left', 'left'); assert code(m) == '#03AB00' and m.hex.get('at') == 6, code(m); m.press('back'); assert not on(m) and did(m) == [] and m.wide.get('focus') == 'entries'
    m = menu('#FFFFFF'); m.down.add('A'); m.press('accept'); m.hit.add('A'); m.tick(); m.hit.clear(); assert code(m) == '#FFFFFF'; m.down.clear(); m.tick(); m.type('A'); assert code(m) == '#AFFFFF'   # a key that was held as it opened
    m.wide.get('leave')(); assert not on(m); of, is_ = m.hex.get('of'), m.hex.get('is'); assert one(of(T([255.0, 0.0, 171.0]))) == '#FF00AB' and one(is_('#FF00AB')) and not any(one(is_(x)) for x in ('hex', '#FF00A', '#FF00AG', 'FF00ABC', None, 5)); assert m.hex.get('rgb')('#010203') is not None and one(m.hex.get('rgb')('#010203')) is one(m.hex.get('rgb')('#010203'))
def test_hex_is_no_other_choice():   # "hex" stands for the code field, so no other setting may have it
    for s in vals(W.settings()): assert 'hex' not in [c.get(1) for c in vals(s.get('choices'))], s.get('id')
def test_behind_a_line():
    m = at(4); m.pages.set(m.pages.n() + 1, T(name='Icon Colors', sub=True, lines=T([T(name=f'List {i}', icon='card', set=T(id=f'colour_{i}', list=f'l{i}', start='pink', hint='The colour.', choices=T([T([c, c.capitalize()]) for c in ('pink', 'blue', 'green', 'red', 'white', 'black', 'grey', 'teal', 'gold', 'lime', 'sand', 'rose', 'plum', 'mint')])), value='') for i in range(40)])))
    pass
    [m.set.set(f'colour_{i}', 'pink') for i in range(40)]; m.press('right'); assert about(m).get('choices') is None; m.press('accept'); t = m.texts(); assert 'Icon Colors' in t and 'List 0' in t and about(m).get('group') == 'Icon Colors · Other'; m.inside()
    for _ in range(25): m.press('down'); m.inside()
    assert 'List 25' in m.texts() and 'List 0' not in m.texts(); m.press('accept', 'up'); assert about(m).get('pick') == 14 and 'Mint' in m.texts(); m.inside(); m.press('accept'); assert did(m) == [('set', 'colour_25', 'mint')]
    m.press('back'); assert 'Circle Size' in m.texts() and 'List 25' not in m.texts() and m.wide.get('model').get('options').get('rows').get(2).get('on') is True, m.texts(); m.press('left'); assert m.wide.get('focus') == 'lists'
    m = at(0); q = T(id='x-pages', name='Menu Categories', bare=True, spots=T(), one='Page'); m.lists.set('x-pages', q); [q.get('spots').set(i + 1, T(id=f'p{i}', name=f'Page {i}', cat=q, page=f'Page {i}', x=0, y=0, z=0, dist=0, nowhere=True)) for i in range(9)]
    m.press('right', *['down'] * 5); assert 'Page 0' not in m.texts(); m.press('accept'); t = m.texts(); assert m.cat is q and 'Page 0' in t and 'Move' in t; m.inside(); m.press('down', 'down'); assert m.spot == 3; n = len(m.log); m.press('right'); assert ('old', 'right') in m.log[n:]; m.press('accept'); assert ('old', 'accept') in m.log[n:]
def test_gone():   # Hint Area: no row any more, and a file that still has it is read as before
    m = at(0, hint=300); m.press('right'); seen = set()
    for g in range(8):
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
            for g in range(8):
                m.device = 'pad' if g % 2 else 'keyboard'; m.press(); m.inside(); m.press('right')
                for _ in range(19 if g == 6 else 10): m.press('down'); m.inside(); n += 1; g != 6 and about(m) and (m.press('right'), m.inside(), m.wide.get('focus') and about(m) and about(m).get('pick') and m.press('left'))
                m.press('left'); m.wide.get('focus') == 'entries' and m.press('left'); m.press('down')
    m = at(0, w=1280, h=720); m.press('right'); m.inside(); m = at(0, w=3840, h=2160); m.press('right'); m.inside(); print('     ', n, 'rows looked at')
def test_nothing_cut():   # no name of a group or a setting ends in dots
    for l in ('en', *LANGS):
        m = at(0, lang=l, teleport=True)
        for g in range(8): m.press('right'); t = m.texts(); m.press('left', 'down'); assert not [w for w in t if w.endswith(('…', '..'))], (l, g, [w for w in t if w.endswith(('…', '..'))])
def test_keybinds():   # pick a row, press any key: it says so everywhere
    m = at(6); t = m.texts(); assert 'Open and close the menu' in t and 'ANY TIME' in t and 'F3' in t; m.inside(); m.press('accept')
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
    m = at(6); m.press('right'); names = set(); b = m.binds
    for _ in range(int(one(b.get('count')()))): names |= set(m.texts()); m.inside(); m.press('down')
    want = [r.get('name') for r in vals(b.get('rows'))]; assert set(want[:-2]) <= names and want[-1] == 'Teleport' not in names, set(want) - names; m.set.set('teleport', True); m.press('down'); assert 'Teleport' in m.texts()
    live = lambda **k: ([m.set.set(i, v) for i, v in k.items()], b.get('refresh')(), {i: b.get('live').get(i) for i in k})[2]; assert all(b.get('live').get(i) == v for i, v in W.BINDS.items()) and b.get('live').get('icons_pad') == 'sticks'
    assert live(flip_pad='LS', icons_pad='sticks')['flip_pad'] == 'LS' and live(icons_pad='LS')['icons_pad'] == 'LS' and live(flip_pad='LS')['flip_pad'] == 'off' and live(icons_pad='sticks', flip_pad='LS')['flip_pad'] == 'LS'   # alone it is let go before, but not the same one twice
    x = live(flip_pad='X', tele_pad='X'); assert x == dict(flip_pad='X', tele_pad='X'), x; assert live(map_pad='X')['map_pad'] == 'X' and b.get('live').get('flip_pad') == b.get('live').get('tele_pad') == 'off'; live(map_pad=True)
    x = dict(flip_pad='X', tele_pad='X', card_code_pad='LS', icons_pad='sticks', card_code_key='C'); assert live(**x) == x; live(card_code_pad='RS')   # as it starts: none in the way of another
    def begin(**k): q = W.load('leonidacollectibles_binds'); l = T(); q.get('add')(l); s = T(); s.d.update({'key': 'F3', 'pad': 'down', 'icons_pad': 'sticks', **{x.get('id'): x.get('start') for x in vals(l)}, 'map_pad': True, 'mark_key': 'Y', **k}); q.get('use')(T(set=s, settings=l)); return s.get('flip_pad'), q.get('live').get('flip_pad'), one(q.get('text')('flip_pad'))
    assert begin(teleport=True) == ('X', 'X', 'X') and begin(teleport=True, map_pad='X', tele_pad='Y') == ('Y', 'Y', 'Y') and begin(map_pad='X') == ('Y', 'Y', 'Y')   # the next place came later: whoever has the mark on X gets the teleport's button for it, or a free one
    assert begin(map_pad='X', teleport=True, tele_pad='off')[1] == 'Y' and begin(map_pad='X', flip_pad='LS')[:2] == ('LS', 'LS') and begin(map_pad='LS')[:2] == ('X', 'X') and begin(flip_pad='off')[:2] == ('off', 'off')
    def before(**k): s = T(); s.d.update({x.get('id'): x.get('start') for x in vals(all_)}); s.d.update({'extra_pad': 'Y', **k}); b.get('make_sort')(s); return s.get('extra_pad'), s.get('sort_pad'), s.get('sort_key')   # settings from before Y sorted: what the player has chosen stays
    all_ = T(); b.get('add')(all_); assert before() == ('LS', 'Y', 'Y') and before(extra_pad='RT') == ('RT', 'Y', 'Y') and before(extra_pad='X', alt_pad='Y') == ('X', 'off', 'Y') and before(extra_key='Y')[2] == 'off' and before(sets_pad='LS')[0] == 'off' and before(sets_pad='LS', show_pad='RS')[0] == 'View'
    u = at(6); u.press('right'); say = lambda: ' '.join(u.texts()); assert 'take X, Y, LS, RS. LT, RT and the D-pad may not work' in say() and "may not work on the game's map" not in say()   # what the open map leaves for the mod
    for i, v, n in (('map_pad', 'LT', 'LT'), ('icons_pad', 'LS + Up', 'Up')): u = at(6, **{i: v}); u.press('right'); assert f"{n} may not work on the game's map" in say(), (i, say())
    read = lambda v: b.get('listen').get('read')('flip_pad', v, None); assert all((one(read(v)) is None) for v in ('Left', 'LT', 'RT')) and one(read('X')) == 'X'
    assert live(map_pad='LS')['map_pad'] == 'LS' and b.get('live').get('icons_pad') == 'off'; assert live(map_pad=False, icons_pad='LS')['icons_pad'] == 'LS'   # the menu's own LS is another time
    assert live(alt_pad='Y')['alt_pad'] == 'off' and live(alt_pad='X', code_pad='RS')['code_pad'] == 'off'; assert live(sets_key='J')['sets_key'] == 'J'; assert live(reveal_key='F')['reveal_key'] == 'off'; assert live(key='F12', hover_key='F12')['hover_key'] == 'off'
if __name__ == '__main__':
    if OUT:
        W.OUT = OUT
        for name, g, keys, k in (('set_general', 0, ['right', 'down'], {}), ('set_map', 3, ['right', 'down'], dict(reach=100)), ('set_markers', 4, ['right', 'up'], {}), ('set_rows', 3, ['right', *['down'] * 5, 'accept', 'up'], {}), ('set_binds', 6, ['right', 'down', 'down', 'down'], {}), ('set_groups_de', 2, ['right', 'down'], dict(lang='de')), ('set_paper', 1, ['right'], dict(theme_name='paper')), ('set_help', 7, ['right', 'down', 'down'], {}), ('set_version', 7, ['right', *['down'] * 5], {}), ('set_guide', 7, ['right'], {}), ('set_missables', 2, ['right', 'up'], dict(missables=False, warn=3))):
            m = at(g, **k); m.device = 'pad' if name == 'set_paper' else 'keyboard'; m.press(*keys); m.page_html(name)
    else:
        bad = 0
        for n, f in list(globals().items()):
            if n.startswith('test_') and callable(f):
                try: f(); print('ok  ', n)
                except Exception as e: import traceback; bad = 1; print('FAIL', n); traceback.print_exc()
        sys.exit(bad)
