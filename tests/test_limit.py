"""The higher limit for map markers, and what the menu says when there are no icons or they still change. python -X utf8 -I tests/test_limit.py [folder for pictures]"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent)); OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else None; sys.argv = sys.argv[:1]; sys.dont_write_bytecode = True
import test_wide as W, test_options as O
from test_wide import D, load, vals
LANGS = ('en', 'de', 'es', 'pt', 'ro', 'ru'); NORMAL, NONE, FAILED = [None, False], ['none', False], ['failed', False]
def menu(use, lang='en', theme='vice', page=2, **k):
    m = W.Menu(theme_name=theme, lang=O.tr(lang), **k); m.use = use; m.wide.get('use')(D({**m.host, 'map_use': lambda: m.use, 'mapped': lambda i: False})); [m.press('tab_right') for _ in range(page - 1)]; m.press(); return m
def test_box():   # only when something is wrong, and never a count
    m = menu(NORMAL); assert 'Map markers' not in m.texts() and m.wide.get('model').get('use') is None; m.inside()
    m.use = NONE; m.tick(); m.frame(); t = ' '.join(m.texts()); assert 'Map markers' in t and 'run install.bat again.' in t, t; m.inside()
    m.use = FAILED; m.tick(); m.frame(); t = ' '.join(m.texts()); assert 'Restart the game' in t, t; m.inside()
def test_all_fit():   # every language, the light theme and a small screen; nothing is cut and nothing leaves the panel
    for l in LANGS:
        for use in (NONE, FAILED):
            for k in ({}, dict(theme='paper'), dict(w=1280, h=720)):
                m = menu(use, l, **k); m.inside(); u = m.wide.get('model').get('use'); t = m.texts(); assert O.tr(l)('Map markers') in t, (l, t); assert all(w in ' '.join(t) for w in str(u.get('say')).split()), (l, u.get('say'), t)
def test_loading():   # while markers are made it says so in every language, and the lists don't move
    for l in LANGS:
        for how in (None, 'none', 'failed'):
            a, b = (menu([how, on], l) for on in (False, True)); b.inside(); L = O.tr(l); assert L('Loading, please wait') in b.texts() and L('Loading, please wait') not in a.texts(), l
            tops = lambda m: [r.get('y') for r in vals(m.wide.get('model').get('lines'))]; assert tops(a) == tops(b)
def test_only_with_lists():   # not on the settings, and not where no list can go on the map
    m = menu(NONE); m.press('tab_left', 'tab_left'); assert m.wide.get('model').get('use') is None and 'Map markers' not in m.texts()
    m = W.Menu(); m.wide.get('use')(D({**m.host, 'map_use': lambda: NONE, 'mapped': lambda i: None})); m.press(); assert 'Map markers' not in m.texts()
def test_the_last_row_shows():   # the lists end above it
    m = menu(FAILED)
    for _ in range(30): m.press('down'); u = m.wide.get('model'); on = [r for r in vals(u.get('lines')) if r.get('on')]; assert not on or on[0].get('y') + 42 <= 750 - 46 - 53 - 8 - 94, on[0].get('y')
    m = menu(NONE, 'de')
    for _ in range(30): m.press('down'); u = m.wide.get('model'); on = [r for r in vals(u.get('lines')) if r.get('on')]; assert u.get('use').get('h') >= 102 and (not on or on[0].get('y') + 42 <= 750 - 46 - 53 - 8 - u.get('use').get('h')), on[0].get('y')
def test_setting():   # it shows what the add-on says, and grey without it
    said, sent, on = [], [], {}
    lim = load('leonidacollectibles_limit'); rows = {}
    m = O.at(4); s = next(r for p in vals(m.pages) if p.get('name') == 'Settings' for r in vals(p.get('lines')) if r.get('set') is not None and r.get('set').get('id') == 'limit').get('set')
    lim.get('use')(D(dict(events=D(dict(on=lambda n, f: on.__setitem__(n, f), emit=lambda n, p: sent.append(p.get('on')))), log=said.append, L=lambda t: t, tell=said.append, row=s, all=said.append)))
    m.press('right', 'up'); a = O.about(m); assert a.get('id') == 'limit' and a.get('dim') is True and 'newest version' in a.get('hint'), a.get('id'); m.inside()
    on['leonida_collectibles:limit'](D(dict(on=True, raised=True, all=3100.0, restart=False, why=''))); m.tick(); m.frame(); a = O.about(m); assert a.get('hint').startswith('Active') and not a.get('dim') and a.get('now') == 2; m.inside(); assert 3100 in said and said[0] == 'marker limit: all 3100, raised true, on true, restart false, why -', said
    for l in LANGS: pass
if __name__ == '__main__':
    if OUT:
        W.OUT = OUT
        for name, use, k in (('count_none_de', NONE, dict(lang='de')), ('count_failed_ru', FAILED, dict(lang='ru')), ('count_none_paper', NONE, dict(theme='paper'))): menu(use, **k).page_html(name)
        sys.exit()
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f): f(); print('ok', n)
