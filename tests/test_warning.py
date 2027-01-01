"""The warning that stands in for the menu: every text fits into one frame of the game in every language, and it comes and goes as it should.
usage: python -X utf8 -I tests/test_warning.py"""
import re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); LIB = HERE.parent / 'scripts/lib'
from minilua import Lua, Table as T, BOLD
from test_wide import base
src = (LIB / 'leonidacollectibles_warning.luau').read_text(encoding='utf-8')
PIECES = 340   # of 360: the message about something else may still be there, and the panel is made of a dozen
calls = []
def world(words):
    n = [0]; seen = []
    def text(s, x, y, o=None):
        n[0] += len(re.sub(r'\s', '', s)); seen.append(s); return [len(s) * 11.0, 30.0]
    def piece(k): return lambda *a: n.__setitem__(0, n[0] + k)
    asked = lambda s, *a: (seen.__class__, calls.append(s), len(s) * 11.0)[2]; draw = T(text=text, measure=asked, line_height=lambda *a: 30.0, font_source=lambda: 'kit', width=lambda: 1920.0, height=lambda: 1080.0, set_alpha=lambda a: None)
    mods = {'leonidacollectibles_ui': T(draw=draw, input=T(name=lambda a: 'Backspace')), 'leonidacollectibles_look': T(colours=T(), panel=piece(9), pill=piece(3)), 'leonidacollectibles_letters': T(pieces=lambda s: T([v for w in s.split() for v in (' ', w)]), **BOLD), 'leonidacollectibles_layer': T()}
    G = dict(require=lambda name: mods[name], string=base()['string'], table=base()['table'], tostring=str, ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)))
    mods['leonidacollectibles_notice'] = (lambda r: r[0] if isinstance(r, list) else r)(Lua(dict(G)).run((LIB / 'leonidacollectibles_notice.luau').read_text(encoding='utf-8'), 'notice'))
    w = Lua(dict(require=lambda name: mods[name], string=base()['string'], table=base()['table'], ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)))).run(src, 'warning'); w = w[0] if isinstance(w, list) else w
    return w, n, seen, lambda s: words.get(s, s)
langs = {'en': {}}
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'tools')); import texts as TEXTS
for c in TEXTS.codes(): langs[c] = TEXTS.language(c)
most = 0
for lang, words in langs.items():
    for why in ('layer', 'old', 'gone', 'error'):
        w, n, seen, L = world(words); w.get('tick')(5.0, why); w.get('draw')(L)
        assert n[0] <= PIECES, (lang, why, n[0]); most = max(most, n[0])
        assert any('GiggleX/LeonidaCollectibles' in s for s in seen) and any('report.bat' in s for s in seen) and all(len(s) * 11 <= 748 for s in seen) and 'Backspace' in seen
        if lang != 'en': assert w.get('WORDS').get(why) not in seen and "The menu can't be shown" not in seen, (lang, why)
one = lambda r: r[0] if isinstance(r, list) else r
w, n, seen, L = world({}); tick = lambda dt, why: one(w.get('tick')(dt, why)); w.get('reset')()
assert tick(0.1, 'gone') == False; w.get('draw')(L); assert not seen      # a menu that is only late
assert tick(0.7, 'gone') == True and w.get('why') == 'gone' and tick(0.1, 'gone') == False   # written to the log once
assert tick(0.1, None) == False; w.get('draw')(L); assert not seen       # the menu is back
assert tick(0.1, 'error') == True; w.get('draw')(L); assert seen         # an error shows at once
before = len(calls); w.get('draw')(L); w.get('draw')(L); assert before > 0 and len(calls) == before   # wrapped once, not on every frame
print(f'ok: {len(langs)} languages, at most {most} of 360 pieces')
