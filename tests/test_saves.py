"""Ticks for each savegame, against a pretend game with 16 slots. usage: python -X utf8 -I tests/test_saves.py"""
import re, struct, sys, math
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
from minilua import Lua, Table as T, LuaError, show
SRC = (HERE.parent / 'scripts/lib/leonidacollectibles_saves.luau').read_text(encoding='utf-8')
BASE = 0x140000000
class Game:
    def __init__(g, disk=None, file=None):
        g.disk = disk if disk is not None else {}; g.file = file if file is not None else {}; g.n = 0; g.writes = 0; g.name = None; g.pending = False; g.logs = []; g.maps = []; g.at = None; g.boot()
    def boot(g):
        g.ticked, g.unsure = T(), T(); [g.ticked.set(i, True) for i in g.file.get('ticked', [])]; g.writes = 0; g.name = None
        def read(at, n):
            at = int(at) - BASE
            if at == 0x78B4880: return ((g.name or '').encode() + b'\0' * 16)[:16]
            assert n == int(n) and 1 <= n <= 4096, 'VISE reads 1 to 4096 bytes'
            slot, off = divmod(at - 0x78B4AD0, 0x138); assert 0 <= slot < 16 and off + n <= 0x138
            return (b'\0' * 8 + g.disk.get(slot, (b'', None))[0].ljust(128, b'\0')).ljust(0x138, b'\0')[off:off + int(n)]
        def pcall(f, *a): return [True, f(*a)]
        def native(n, sig): return g.pending if 'LOAD_PENDING' in n else hex(g.writes)
        def match(s, p):
            m = re.match(p.replace('%d', r'\d').replace('%x', '[0-9a-f]').replace(')|(', r')\|(').replace('[^|]', '[^|]'), s); return list(m.groups()) if m else [None]
        def load(t):
            g.ticked.d.clear(); g.unsure.d.clear()
            for i in (g.file.get('ticked', []) if t is None else t.d): g.ticked.set(i, True)
        def keep(k, t): g.file[k] = [t.d[i + 1] for i in range(t.n())]; return True
        G = dict(vise=T(memory=T(read=read), native=T(call=native)), pcall=pcall, tonumber=lambda v, b=None: v if isinstance(v, (int, float)) else float(v) if '.' in v else int(v, b or (16 if v[:2] == '0x' else 10)), tostring=show,
                 buffer=T(readstring=lambda b, o, n: b[int(o):int(o) + int(n)].decode('latin1')), pairs=lambda t: iter([[k, v] for k, v in list(t.d.items())]), ipairs=lambda t: ([i, t.get(i)] for i in range(1, t.n() + 1)),
                 math=T(max=max, floor=math.floor), string=T(match=match, sub=lambda s, i, j: s[int(i) - 1:int(j)], byte=lambda s, i: ord(s[int(i) - 1]), format=lambda f, *a: f % a),
                 table=T(insert=lambda t, v: t.set(t.n() + 1, v), concat=lambda t: ''.join(t.d[i + 1] for i in range(t.n()))))
        G['string'].set('len', len)
        g.at_place = {}
        def pack(ids, skip): # as in lib/leonidacollectibles_ticks.luau
            on = set()
            for i in g.ticked.d:
                if i not in skip.d:
                    if i not in g.at_place: g.at_place[i] = ids.n() + 1; ids.set(g.at_place[i], i)
                    on.add(int(g.at_place[i]) - 1)
            return ''.join('%x' % sum(1 << b for b in range(4) if i + b in on) for i in range(0, max(on, default=-1) + 1, 4))
        g.m = Lua(G).run(SRC, 'saves')[0]
        g.m.get('use')(T(log=g.logs.append, keep_lines=keep, get=lambda k: T(g.file.get(k, [])), known=lambda ids: g.at_place.update({v: i for i, v in ids.d.items()}), pack=pack, unsure=lambda: g.unsure, sure=lambda: g.unsure.d.clear(), load=load, progress=lambda: g.at, picked=lambda slot, own: g.maps.append(('load', slot, own)), saved=lambda slot: g.maps.append(('save', slot))))
    def go(g, sec=12, fell=False):
        for _ in range(sec * 2): g.m.get('look')(0.5, BASE, fell)
    def load(g, slot, seen=True):
        if seen: g.pending = True; g.go(2); g.pending = False
        g.name = 'SARC%04d' % slot; g.go()
    def save(g, slot, late=1): g.writes += 1; g.go(late); g.n += 1; g.disk[slot] = (b'Chapter %d ' % g.n, None); g.name = 'SARC%04d' % slot; g.go()
    def hand(g, i, on=True): g.ticked.set(i, on or None); g.m.get('changed')() == [True] or g.file.__setitem__('ticked', list(g.ticked.d))
    def auto(g, i): g.ticked.set(i, True); g.unsure.set(i, True); g.m.get('changed')()
    def has(g): return sorted(g.ticked.d)
    def load_with_a_write(g, slot, autosave=False):   # seen in a log of 1 January 2027: the count of writes went up while a save was loaded
        g.pending = True; g.go(1); g.writes += 1; g.go(1); g.pending = False; g.name = 'SARC%04d' % slot; g.go(1)
        if autosave: g.writes += 1; g.n += 1; g.disk[15] = (b'Auto %d' % g.n, None); g.name = 'SARC0015'
        g.go()
def old(*slots): return {i: (b'old %d' % i, None) for i in slots}
def test_two_slots():
    g = Game(old(0, 1)); g.load(0); g.hand('a'); g.save(0); g.load(1); assert g.has() == [], g.logs; g.hand('b'); g.load(0); assert g.has() == ['a']; g.load(1); assert g.has() == ['b']
def test_older_save():
    g = Game(old(0)); g.load(0); g.hand('a'); g.save(2); g.auto('b'); g.save(3); g.hand('c'); assert g.has() == ['a', 'b', 'c']; g.load(2); assert g.has() == ['a'], g.logs; g.load(3); assert g.has() == ['a', 'b', 'c']
def test_autosave_of_two_playthroughs():
    g = Game(old(0, 1)); g.load(0); g.hand('a'); g.save(15); g.load(1); g.hand('b'); g.save(15); g.load(0); g.load(15); assert g.has() == ['b'], g.logs
def test_restart(): g = Game(old(0)); g.load(0); g.hand('a'); g.save(4); g.boot(); assert g.has() == []; g.load(4); assert g.has() == ['a'], g.logs
def test_hand_tick_without_saving(): g = Game(old(0)); g.load(0); g.hand('a'); g.boot(); g.load(0); assert g.has() == ['a']
def test_counted_tick_goes_with_an_unsaved_game():
    g = Game(old(0)); g.load(0); g.auto('x'); g.load(0); assert g.has() == [], g.logs; g.auto('y'); g.save(0); g.load(0); assert g.has() == ['y']
def test_same_slot_without_the_load_signal(): g = Game(old(0)); g.load(0); g.save(0); g.auto('x'); g.m.get('look')(0.5, BASE, True); g.go(3); assert g.has() == []
def test_other_slot_without_the_load_signal(): g = Game(old(0, 1)); g.load(0); g.hand('a'); g.load(1, seen=False); assert g.has() == []
def test_new_game():   # nothing is loaded, the name of the old save stays, only the progress starts again
    for late in (0.0, None):
        g = Game(old(0)); g.at = 53.7; g.load(0); g.hand('a'); g.save(0); g.auto('x'); g.at = late; g.go(); assert g.has() == [], g.logs
        g.hand('n'); g.auto('m'); assert g.has() == ['m', 'n']; g.at = 0.4; g.go(); assert g.has() == ['m', 'n'], g.logs
        g.save(15); g.hand('o'); g.at = 53.7; g.load(0); assert g.has() == ['a'], g.logs; g.at = 0.4; g.load(15); assert g.has() == ['m', 'n', 'o'], g.logs
        g.boot(); g.load(15); assert g.has() == ['m', 'n', 'o']; g.at = 53.7; g.load(0); assert g.has() == ['a']
def test_new_game_from_the_autosave():   # its slot is written over by the new game
    g = Game(old(15)); g.at = 30.0; g.load(15); g.hand('a'); g.save(15); g.at = 0.0; g.go(); assert g.has() == []; g.save(15); assert g.has() == []; g.at = 0.0; g.load(15); assert g.has() == [], g.logs
def test_new_game_before_an_update_of_the_mod():   # ticks from 1.1 have no progress next to them
    g = Game(old(0)); g.load(0); g.hand('a'); g.save(0); assert 'save_at' not in g.file or not g.file['save_at']; g.boot(); g.at = 40.0; g.load(0); assert g.has() == ['a']; g.at = 0.0; g.go(); assert g.has() == [], g.logs
    g = Game(old(0)); g.load(0); g.hand('a'); g.save(0); g.boot(); g.at = 0.0; g.load(0); assert g.has() == [], g.logs
def test_saved_without_the_mod():   # another playthrough went into the slot; further on in the same one is fine
    g = Game(old(0)); g.at = 50.0; g.load(0); g.hand('a'); g.save(0); g.boot(); g.at = 51.0; g.load(0); assert g.has() == ['a']; g.boot(); g.at = 20.0; g.load(0); assert g.has() == [], g.logs; g.hand('b'); g.boot(); g.load(0); assert g.has() == ['b']
def test_a_reading_that_is_missing_or_late():
    g = Game(old(0)); g.at = 50.0; g.load(0); g.hand('a'); g.save(0); g.auto('x'); g.at = None; g.go(1); g.at = 50.0; g.go(); assert g.has() == ['a', 'x'], g.logs
    g.save(0); g.boot(); g.at = 0.0; g.load(0); assert g.has() == []; g.at = 50.0; g.go(); assert g.has() == ['a', 'x'], g.logs
def test_shared_ticks_and_a_new_game(): g = Game(old(0), {'ticked': ['s']}); g.at = 0.0; g.load(0); assert g.has() == [], g.logs
def test_ticks_of_empty_slots():
    g = Game(old(0, 15), {'save_ids': ['a'], 'saves': ['0|x|1', '1|?|1', '15|?|1']}); g.load(0); assert g.file['saves'] == ['0|x|1', '15|?|1'], g.file; g.load(1); assert g.has() == []
def test_shared_ticks_carry_over(): g = Game(old(0, 1), {'ticked': ['s']}); g.load(0); assert g.has() == ['s']; g.hand('s', False); g.load(1); assert g.has() == ['s']; g.load(0); assert g.has() == []
def test_nothing_known_keeps_the_shared_list(): g = Game(); g.go(); g.hand('a'); assert g.file == {'ticked': ['a']}; g.boot(); assert g.has() == ['a']
def test_whole_list_made_anew():   # seen in a log: 1, 2, 3 (empty), 0 and 15 all looked changed after one autosave
    disk = old(0, 15); disk.update({i: (b'x', None) for i in (1, 2, 3)}); g = Game(disk); g.load(0); g.hand('zero'); g.save(0); g.load(15); g.hand('auto'); g.hand('zero', False)
    g.writes += 1; g.go(1)
    for i in (0, 15): g.disk[i] = (b'again %d' % i, None)
    for i in (1, 2, 3): g.disk[i] = (b'', None)
    g.go(); assert len([x for x in g.logs if x.startswith('saved to 15')]) == 1 and not [x for x in g.logs if x.startswith(('saved to 1 ', 'saved to 2', 'saved to 3'))], g.logs
    assert g.has() == ['auto']; g.load(0); assert g.has() == ['zero'], g.logs; g.load(15); assert g.has() == ['auto']
def test_a_write_while_it_loads():   # the marks of the save before must not go into the one that is loaded, nor its own get lost
    g = Game(old(1, 2, 15)); g.at = 1.5; g.load(2); g.hand('two'); g.at = 53.9; g.load_with_a_write(1); assert g.has() == [], g.logs
    g.hand('one'); g.at = 1.5; g.load_with_a_write(2); assert g.has() == ['two'], g.logs; g.at = 53.9; g.load_with_a_write(1); assert g.has() == ['one'], g.logs; g.boot(); g.load(1); assert g.has() == ['one']
    g.at = 1.5; g.load(2); assert g.has() == ['two']; g.hand('three'); g.at = 53.9; g.load_with_a_write(1, autosave=True); assert g.has() == ['one'], g.logs   # and an autosave right after it
    g.at = 1.5; g.load(2); assert g.has() == ['three', 'two']; g.at = 53.9; g.load(15); assert g.has() == ['one'], g.logs
def test_header_does_not_change(): g = Game(old(0)); g.load(0); g.hand('a'); g.writes += 1; g.go(); g.load(0); assert g.has() == ['a']
def test_many():
    g = Game(old(0)); g.load(0); want = ['spot-%05d-%d' % (i, i * 7) for i in range(1500)]
    for i in want: g.ticked.set(i, True)
    for s in range(16): g.save(s)
    size = sum(len(x) + 1 for k in ('save_ids', 'saves') for x in g.file[k]); assert size < 40000, size; g.load(0); assert g.has() == want
if __name__ == '__main__':
    bad = 0
    for n, f in list(globals().items()):
        if n.startswith('test_'):
            try: f(); print('ok  ', n)
            except Exception as e: bad += 1; print('FAIL', n, type(e).__name__, str(e)[-500:])
    sys.exit(bad > 0)
