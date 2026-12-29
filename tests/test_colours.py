"""Every colour a file draws with is there, in every theme. A missing one is not an error in the game: it falls back to another, or to nothing."""
import re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); LIB = HERE.parent / 'scripts/lib'
from test_wide import Menu, vals
def code(name): return re.sub(r'--[^\n]*', '', (LIB / f'leonidacollectibles_{name}.luau').read_text(encoding='utf-8'))
def used(name): return set(re.findall(r'\bC\.([a-z]+\d?)\b', code(name)))
THEMES = re.findall(r'\{ "(\w+)", "\w+" \}', re.search(r'look\.choices = (.*)', code('look'))[1])
MENU = ('wide', 'options', 'mapcard')   # these draw with the menu's own colours (colours() in wide)
PLAIN = ('menu', 'search', 'box', 'notice')   # these with those of the simple menu (look)
MAYBE = {'box'}   # mapcard: C.box or C.s1, there is none on purpose
def table(theme): c = Menu(theme).wide.get('colours')(); return {k: vals(v) for k, v in (c[0] if isinstance(c, list) else c).d.items()}
def test_menu():
    assert len(THEMES) == 6, THEMES
    for t in THEMES:
        have = table(t)
        for f in MENU: assert not used(f) - set(have) - MAYBE, (t, f, used(f) - set(have) - MAYBE)
def test_simple_menu():
    have = set(re.findall(r'(\w+) = \{', re.search(r'vice = \{(.*?)\},\n    tide', code('look'), re.S)[0])) | {'green', 'gold', 'fold'}
    for f in PLAIN: assert not used(f) - have, (f, used(f) - have)
def test_cards():
    for t in THEMES:   # a card runs from the colour of the top bar down to that of the columns
        c = table(t); mix = lambda a, b, p: [a[i] + (b[i] - a[i]) * p for i in range(3)]
        for name, want in (('card0', mix(c['head'], [255] * 3, .1)), ('card1', mix(c['side'], c['head'], .88)), ('card2', mix(c['side'], c['head'], .42))):
            assert all(abs(a - b) < 1.01 for a, b in zip(c[name], want)), (t, name, c[name], want)
        assert max(abs(a - b) for a, b in zip(c['card1'], c['side'])) > 10, t
if __name__ == '__main__':
    bad = 0
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f):
            try: f(); print('ok  ', n)
            except Exception as e: bad += 1; print('FAIL', n, type(e).__name__, e)
    sys.exit(bad > 0)
