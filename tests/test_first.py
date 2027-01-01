"""The notice of the first start: the key that is set, on both devices; it stays until the menu was opened, over any number of starts; it fits in every language.
usage: python -X utf8 -I tests/test_first.py"""
import re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); sys.path.insert(0, str(HERE.parent / 'tools')); LIB = HERE.parent / 'scripts/lib'
from minilua import Lua, Table as T, BOLD
from test_wide import base
import texts as TEXTS
one = lambda r: r[0] if isinstance(r, list) and r else r if r != [] else None
LETTERS = T(pieces=lambda s: T([v for w in s.split() for v in (' ', w)]), **BOLD)
SIZE = 0.42   # how wide a letter is for its size: a little more than in the fonts
def lib(name, **more):
    G = base(); G.update(tostring=str, ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)), require=lambda n: more[n.removeprefix('leonidacollectibles_')]); return one(Lua(G).run((LIB / f'leonidacollectibles_{name}.luau').read_text(encoding='utf-8'), name))
class World:
    def __init__(w, words={}, layer=True, saved=('first',), key='F3', pad=False):
        w.key, w.pad, w.hidden, w.none, w.store, w.log, w.ops = key, pad, False, not layer, {k: 1 for k in saved}, [], []
        w.notice = lib('notice', letters=LETTERS, layer=T(image=lambda *a: True)); w.notice.set('open', lambda: False); w.notice.set('hidden', lambda: w.hidden)
        w.first = lib('first', notice=w.notice)
        w.first.get('use')(T(L=lambda s: words.get(s, s), key=lambda: [w.key, w.pad], hidden=lambda: w.hidden, none=lambda: w.none, log=w.log.append, storage=T(get=lambda k: w.store.get(k), remove=lambda k: w.store.pop(k, None))))
        op = lambda n: lambda *a: w.ops.append((n, *a))
        d = dict(text=lambda s, x, y, o: w.ops.append(('text', s, x, y, o.get('size'))), rect=op('rect'), measure=lambda s, size, face=None: len(s) * size * SIZE, font_source=lambda: 'layer' if layer else 'kit', width=lambda: 1920.0, set_alpha=lambda a: None)
        if layer: d.update(shade=op('shade'), colours=lambda: w.colours, button_width=lambda n, h: n.count('+') * 20 + (n.count('+') + 1) * (h + 8) - 8, buttons=op('buttons'))
        w.colours = T(**{k: T([1.0, 2.0, 3.0, 1.0]) for k in 'side panel head head2 accent accent2 ink text soft gold s2'.split()}); w.draw = T(**d)
    def frame(w, open=False, id='en'): w.ops.clear(); w.first.get('tick')(0.1, open, True); return w.first.get('draw')(w.draw, w.colours, id, 102.0)
    def texts(w): return [o[1] for o in w.ops if o[0] == 'text']
def test_stays():
    w = World(); assert one(w.frame()) > 400 and {'F3', 'Open the menu', 'Setup', 'github.com/GiggleX/LeonidaCollectibles', 'LEONIDA'} <= set(w.texts())
    for _ in range(3000): r = w.frame()
    assert one(r) > 400 and w.store == {'first': 1}; w.hidden = True; assert one(w.frame()) is None and not w.ops; w.hidden = False; assert one(w.frame()) > 400
    w = World(saved=tuple(w.store)); assert one(w.frame()) > 400   # the next start of the game
    assert one(w.frame(open=True)) is None and w.store == {} and one(w.frame()) is None and one(World(saved=()).frame()) is None and any('gone for good' in x for x in w.log)
    w = World(saved=('hello',)); assert one(w.frame()) is None and w.store == {}
def test_key():   # what is set, for the device in use, as soon as it changes
    w = World(key='Right Ctrl'); w.frame(); assert 'Right Ctrl' in w.texts() and 'F3' not in w.texts(); w.key = 'F7'; w.frame(); assert 'F7' in w.texts() and 'Hold the first button, then press the second.' not in w.texts()
    w.key, w.pad = 'LT + X', True; w.frame(); assert 'Hold the first button, then press the second.' in w.texts() and [o[1] for o in w.ops if o[0] == 'buttons'] == ['LT + X'] and 'F7' not in w.texts()
def test_waits_for_the_add_on():
    w = World(layer=False); w.none = False; assert one(w.frame()) is None; w.none = True; r = w.frame(); assert r[1] is True and 'F3' in w.texts() and "The menu can't be shown yet" in ' '.join(w.texts()) and 'Missables: Warning' not in w.texts()
    w.key, w.pad = 'R3 + Down', True; w.frame(); assert all(x in ' '.join(w.texts()) for x in ('R3 + Down', 'Press these buttons to see why and what helps.', 'Shown once. It stays until you press them.'))
def test_fits():
    for c in ['en', *TEXTS.codes()]:
        words = {} if c == 'en' else TEXTS.language(c)
        want = [x for t in ('TEXT', 'SHORT') for x in World().first.get(t).d.values()]; late = [x for x in want if c != 'en' and x not in words]; late and print('     ', c, len(late), 'texts not translated yet')   # that is done once, before a release
        for layer in (True, False):
            for key, pad in (('F3', False), ('Right Shift', False), ('R3 + Down', True)):
                w = World(words, layer, key=key, pad=pad); h = one(w.frame()) - 102; left, wide = 1920 - 48 - (640 if layer else 460), 640 if layer else 460
                for o in w.ops:
                    if o[0] == 'text': assert o[2] >= left + 16 and o[2] + len(o[1]) * o[4] * SIZE <= left + wide - 5 and 102 <= o[3] and o[3] + o[4] <= 102 + h, (c, layer, key, o)
                rows = sorted((o[3], o[4], o[2], len(o[1]) * o[4] * SIZE, o[1]) for o in w.ops if o[0] == 'text')
                for i, a in enumerate(rows):
                    for b in rows[i + 1:]: assert b[0] >= a[0] + a[1] * .8 or b[2] >= a[2] + a[3] or a[2] >= b[2] + b[3], (c, layer, key, a, b)
                assert h < 620 if layer else sum(len(re.sub(r'\s', '', t)) for t in w.texts()) <= 300, (c, layer, h, sum(len(re.sub(r'\s', '', t)) for t in w.texts()))
def test_messages():   # the same look; the logo where a message has no title of its own; one that waits, for as long as something loads
    for layer in (True, False):
        w = World(layer=layer); say = w.notice.get('show'); draw = lambda: (w.ops.clear(), w.notice.get('tick')(0.1), w.notice.get('draw')(w.draw, w.colours, 500.0), w.texts())[3]
        say('one', T(title='Leonida Collectibles')); assert draw() == ['LEONIDA', 'COLLECTIBLES', 'one'] and [o for o in w.ops if o[0] == 'rect'][0][1:5] == (1412.0, 500.0, 460, 40 + 12 + 25 + 13)
        w.notice.get('wait')('Loading, please wait'); [w.notice.get('wait')('Loading, please wait') or draw() for _ in range(900)]; assert draw()[-1] == 'Loading, please wait'
        w.notice.get('wait')(None); assert draw()[-1] == 'one'; [draw() for _ in range(80)]; assert draw() == []; say('two', T(title='Keybinds')); assert draw() == ['Keybinds', 'two']
if __name__ == '__main__':
    bad = 0
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f):
            try: f(); print('ok  ', n)
            except Exception as e: import traceback; traceback.print_exc(limit=-1); print('FAIL', n, str(e)[:300]); bad += 1
    sys.exit(bad)
