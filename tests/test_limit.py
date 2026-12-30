"""The higher limit for map markers, and how many there are, below the lists. python -X utf8 -I tests/test_limit.py [folder for pictures]"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent)); OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else None; sys.argv = sys.argv[:1]; sys.dont_write_bytecode = True
import test_wide as W, test_options as O
from test_wide import D, load, vals
LANGS = ('en', 'de', 'es', 'pt', 'ro', 'ru'); NORMAL, NEAR, FULL = [1240.0, 2280.0], [2240.0, 2280.0, 'near'], [3010.0, 3030.0, 'full']
def menu(use, lang='en', theme='vice', page=2, **k):
    m = W.Menu(theme_name=theme, lang=O.tr(lang), **k); m.use = use; m.wide.get('use')(D({**m.host, 'map_use': lambda: m.use, 'mapped': lambda i: False})); [m.press('tab_right') for _ in range(page - 1)]; m.press(); return m
def test_count():
    m = menu(NORMAL); t = m.texts(); assert 'Map markers' in t and '1240 of 2280' in t, t; m.inside(); assert m.wide.get('model').get('use').get('say') is None
    m.use = NEAR; m.tick(); m.frame(); t = ' '.join(m.texts()); assert '2240 of 2280' in t and 'Neighbouring ones more than 2 km from you share an icon.' in t, t; m.inside()
    m.use = FULL; m.tick(); m.frame(); t = ' '.join(m.texts()); assert '3010 of 3030' in t and 'left out' in t, t; m.inside()
def test_all_fit():   # every language, the light theme and a small screen; nothing is cut and nothing leaves the panel
    for l in LANGS:
        for use in (NORMAL, NEAR, FULL):
            for k in ({}, dict(theme='paper'), dict(w=1280, h=720)):
                m = menu(use, l, **k); m.inside(); u = m.wide.get('model').get('use'); t = m.texts(); assert O.tr(l)('Map markers') in t, (l, t)
                if u.get('say'): assert all(w in ' '.join(t) for w in str(u.get('say')).split()), (l, u.get('say'), t)
def test_loading():   # while markers are made: it says so in every language, whole, in the place of the name, and nothing else moves
    boxes = lambda m: [[round(v, 2) for v in a[:4]] for n, a in m.ops if n == 'draw_rect']
    for l in LANGS:
        for k in ({}, dict(theme='paper'), dict(w=1280, h=720)):
            for said in (None, 'near', 'full'):
                a, b = (menu([1240.0, 2280.0, said, on], l, **k) for on in (False, True)); b.inside(); s, t = a.texts(), b.texts(); L = O.tr(l)
                assert L('Loading, please wait') in t and not any('1240' in x for x in t) and any('1240' in x.replace(',', '').replace('.', '') for x in s) and L('Map markers') not in t, (l, t); assert L('Loading, please wait') not in s and L('Map markers') in s and boxes(a) == boxes(b), l
def test_only_with_lists():   # not on the settings, and not where no list can go on the map
    m = menu(NORMAL); m.press('tab_left', 'tab_left'); assert m.wide.get('model').get('use') is None and 'Map markers' not in m.texts()
    m = W.Menu(); m.wide.get('use')(D({**m.host, 'map_use': lambda: NORMAL, 'mapped': lambda i: None})); m.press(); assert 'Map markers' not in m.texts()
def test_the_last_row_shows():   # the lists end above it
    m = menu(FULL)
    for _ in range(30): m.press('down'); u = m.wide.get('model'); on = [r for r in vals(u.get('lines')) if r.get('on')]; assert not on or on[0].get('y') + 42 <= 750 - 46 - 53 - 8 - 94, on[0].get('y')
    m = menu(NEAR, 'de')
    for _ in range(30): m.press('down'); u = m.wide.get('model'); on = [r for r in vals(u.get('lines')) if r.get('on')]; assert u.get('use').get('h') >= 115 and (not on or on[0].get('y') + 42 <= 750 - 46 - 53 - 8 - u.get('use').get('h')), on[0].get('y')
def test_setting():   # it shows what the add-on says, and grey without it
    said, sent, on = [], [], {}
    lim = load('leonidacollectibles_limit'); rows = {}
    m = O.at(3); s = next(r for r in vals(m.pages.get(m.pages.n()).get('lines')) if r.get('set') is not None and r.get('set').get('id') == 'limit').get('set')
    lim.get('use')(D(dict(events=D(dict(on=lambda n, f: on.__setitem__(n, f), emit=lambda n, p: sent.append(p.get('on')))), log=said.append, L=lambda t: t, tell=said.append, row=s, all=said.append)))
    m.press('right', *['down'] * 5); a = O.about(m); assert a.get('id') == 'limit' and a.get('dim') is True and 'newest version' in a.get('hint'), a.get('id'); m.inside()
    on['leonida_collectibles:limit'](D(dict(on=True, raised=True, all=3100.0, restart=False, why=''))); m.tick(); m.frame(); a = O.about(m); assert a.get('hint').startswith('Active') and not a.get('dim') and a.get('now') == 2; m.inside(); assert 3100 in said and said[0] == 'marker limit: all 3100, raised true, on true, restart false, why -', said
    for l in LANGS: pass
if __name__ == '__main__':
    if OUT:
        W.OUT = OUT
        for name, use, k in (('count_normal', NORMAL, {}), ('count_near_de', NEAR, dict(lang='de')), ('count_full_ru', FULL, dict(lang='ru')), ('count_full_paper', FULL, dict(theme='paper'))): menu(use, **k).page_html(name)
        sys.exit()
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f): f(); print('ok', n)
