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
    layer = {'notice': {'side', 'head2', 'accent2'}}   # only once it has asked the layer for its colours
    for f in PLAIN: assert not used(f) - have - layer.get(f, set()), (f, used(f) - have)
if __name__ == '__main__':
    bad = 0
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f):
            try: f(); print('ok  ', n)
            except Exception as e: bad += 1; print('FAIL', n, type(e).__name__, e)
    sys.exit(bad > 0)
