"""The subcategories on the map of each savegame. usage: python -X utf8 -I tests/test_mapsets.py"""
import re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T, show
SRC = (HERE.parent / 'scripts/lib/leonidacollectibles_mapsets.luau').read_text(encoding='utf-8')
def fill(v):
    t = T()
    for i, x in enumerate(v): t.set(i + 1, x)
    return t
def seq(t): return [t.get(i) for i in range(1, t.n() + 1)]
class Mod:
    def __init__(m, now, file=None):
        m.now = list(now); m.file = {} if file is None else file; m.logs = []; m.cur = None; m.known = False
        def match(s, p): r = re.match(p.replace('%a', '[a-z]').replace('%d', r'\d').replace('|', r'\|'), s); return list(r.groups()) if r else [None]
        def keep(k, t): m.file[k] = seq(t); return True
        G = dict(ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)), tonumber=lambda v: int(v), math=T(max=max),
                 string=T(match=match, sub=lambda s, i, j: s[int(i) - 1:int(j)], gmatch=lambda s, p: iter([[x] for x in s.split()])),
                 table=T(insert=lambda t, v: t.set(t.n() + 1, v), concat=lambda t, by='': by.join(seq(t))))
        m.m = Lua(G).run(SRC, 'mapsets')[0]
        m.m.get('use')(T(log=m.logs.append, get=lambda k: fill(m.file.get(k, [])), keep_lines=keep, now=lambda: fill(m.now), apply=lambda l: setattr(m, 'now', seq(l))))
    def turn(m, line): m.now.remove(line) if line in m.now else m.now.append(line); m.m.get('changed')(m.cur, m.known)
    def load(m, slot, own=True): m.cur, m.known = slot, True; m.m.get('loaded')(slot, own)
    def save(m, slot): m.cur = slot; m.m.get('written')(slot)
    def new_game(m): m.cur, m.known = None, True
def test_as_nico_tried_it():   # off in one save, on in the other, and back
    m = Mod(['book:1', 'mural:1']); m.load(2); m.load(1); assert m.now == ['book:1', 'mural:1']; m.turn('animal:1'); m.save(1); m.load(2); assert m.now == ['book:1', 'mural:1'], m.now
    m.turn('mural:1'); m.load(1); assert m.now == ['book:1', 'mural:1', 'animal:1']; m.load(2); assert m.now == ['book:1']
    again = Mod(['book:1'], m.file); again.load(1); assert again.now == ['book:1', 'mural:1', 'animal:1']
def test_what_there_was_before(): m = Mod(['book:1', 'card:3']); m.load(5); m.turn('card:3'); m.load(9); assert m.now == ['book:1', 'card:3']   # the one selection of 1.5.0 goes to each save
def test_autosave(): m = Mod(['book:1']); m.load(1); m.turn('tag:1'); m.save(15); m.load(2); assert m.now == ['book:1']; m.load(15); assert m.now == ['book:1', 'tag:1']
def test_new_game():   # it has no slot until it is saved, and changes no other save
    m = Mod(['book:1']); m.load(1); m.new_game(); m.turn('tag:1'); m.load(1); assert m.now == ['book:1']; m.new_game(); m.turn('egg:2'); m.save(3); m.load(1); assert m.now == ['book:1']; m.load(3); assert m.now == ['book:1', 'egg:2']
def test_switched_before_the_save_is_known(): m = Mod(['book:1']); m.turn('tag:1'); m.load(1); assert m.now == ['book:1', 'tag:1']; m.load(2); assert m.now == ['book:1']
def test_another_playthrough_in_the_slot(): m = Mod(['book:1']); m.load(1); m.turn('tag:1'); m.load(2); m.load(1, own=False); assert m.now == ['book:1']
def test_all_off_and_everything(): m = Mod(['book:1']); m.load(1); m.turn('book:1'); m.turn('all-100'); m.load(2); m.load(1); assert m.now == ['all-100']; m.turn('all-100'); m.load(2); m.load(1); assert m.now == []
def test_size(): m = Mod([c + d + ':1' for c in 'abcdefgh' for d in 'abcdefghij']); [m.save(i) for i in range(16)]; assert sum(len(x) + 1 for x in m.file['maps']) < 3000
if __name__ == '__main__':
    bad = 0
    for n, f in list(globals().items()):
        if n.startswith('test_'):
            try: f(); print('ok  ', n)
            except Exception as e: bad += 1; print('FAIL', n, type(e).__name__, str(e)[-500:])
    sys.exit(bad > 0)
