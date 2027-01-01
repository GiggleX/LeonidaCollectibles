"""leonidacollectibles_extras on the map, and the settings of the menu's keys (leonidacollectibles_binds). Run: python tests/test_extras.py"""
import sys
from pathlib import Path
sys.dont_write_bytecode = True; sys.path.insert(0, str(Path(__file__).resolve().parent))
import test_wide as W
T, D, load, vals = W.T, W.D, W.load, W.vals

def world():
    e = load('leonidacollectibles_extras'); s = T(); s.log = []
    line = lambda cat, group: T(cat=cat, name=cat, group=group)
    s.pages = T([T(tab=True, lines=T([line('card', 1), line('watch', 2), line('safe', 2)])), T(tab=True, lines=T([line('flamingo', 1), line('safe', 1)])), T(lines=T([line('clothes', 2)]))])
    shades = s.shades = T([T(key='list-card', cat=T(id='card'), view=3), T(key='tour', cat=T(id='watch')), T(key='list-watch', cat=T(id='watch'), view=2), T(key='list-safe', cat=T(id='safe'), view=1), T(key='all-100', cat=T(id='watch'))])
    def off(key):
        i = next(i for i, x in enumerate(vals(shades), 1) if x.get('key') == key); left = [x for x in vals(shades) if x.get('key') != key]; [shades.set(k + 1, left[k] if k < len(left) else None) for k in range(len(left) + 1)]; s.log.append('off ' + key)
    e.get('use')(D(dict(shades=shades, off=off, back=lambda l: s.log.append(('back', vals(l))), mini=lambda: s.log.append('mini')))); return s, e
one = lambda x: x[0] if isinstance(x, list) else x
def test_map():
    s, e = world(); on, off = T(complete=False, hide_extras=True), T(complete=True, hide_extras=True)
    assert one(e.get('lines')(s.pages, on)); e.get('map')()   # only the extras leave, not what 100% needs too, nor a tour or the 100% view
    assert [x.get('key') for x in vals(s.shades)] == ['list-card', 'tour', 'list-safe', 'all-100'] and s.log == ['off list-watch', 'mini'] and vals(e.get('aside')) == ['watch:2']
    assert one(e.get('away')('watch')) and not one(e.get('away')('safe')) and not one(e.get('away')(None)) and not one(e.get('away')('clothes'))
    assert not one(e.get('lines')(s.pages, on)); s.log.clear()
    assert one(e.get('lines')(s.pages, off)); e.get('map')(); assert s.log == [('back', ['watch:2']), 'mini'] and vals(e.get('aside')) == [] and not one(e.get('away')('watch'))
def test_kinds():   # Wyman's cars follow the edition, meteorites the setting; also while Completionist is hidden
    e = load('leonidacollectibles_extras'); w, m = T(cat='wyman', name='w', group=3, misc=True, kind='wyman'), T(cat='meteorite', name='m', group=3, misc=True, kind='meteorites'); pages = T([T(tab=True, lines=T([T(cat='card', name='c', group=1), w, m]))])
    k = lambda owns=False, **set_: (one(e.get('kinds')(pages, T(**set_), owns)), w.get('group'), w.get('misc'), m.get('group'), m.get('misc'))
    assert k(meteorites=False) == (False, 3, True, 3, True) and k(True, meteorites=False) == (True, 2, False, 3, True) and k(False, meteorites=True) == (True, 3, True, 2, False)
    assert k(True, meteorites=True)[:2] == (True, 2) and k(True, meteorites=True)[0] is False
    hide = dict(complete=False, hide_extras=True); names = lambda: [l.get('name') for l in vals(pages.get(1).get('lines'))]
    assert one(e.get('lines')(pages, T(**hide))) and names() == ['c'] and k(False, meteorites=True)[:2] == (True, 3) and one(e.get('lines')(pages, T(**hide))) and names() == ['c', 'w'] and one(e.get('lines')(pages, T(complete=True))) and names() == ['c', 'w', 'm']
def test_veiled():   # a list of an edition the player does not have is off the menu and the map, whatever the settings are
    s, e = world(); on = T(complete=True); e.get('veiled').set('watch', True); assert one(e.get('lines')(s.pages, on)); e.get('map')()
    assert 'off list-watch' in s.log and one(e.get('away')('watch')) and not one(e.get('away')('safe')) and [l.get('cat') for l in vals(s.pages.get(1).get('lines'))] == ['card', 'safe'] and not one(e.get('lines')(s.pages, on))
    s.log.clear(); e.get('veiled').set('watch', None); assert one(e.get('lines')(s.pages, on)); e.get('map')(); assert s.log == [('back', ['watch:2']), 'mini'] and [l.get('cat') for l in vals(s.pages.get(1).get('lines'))] == ['card', 'watch', 'safe']
def test_toward():   # what also counts toward a 100% list stays until that one is full
    s, e = world(); hide = T(complete=False, hide_extras=True); green = T(known=True, part=0.5); lines = s.pages.get(1).get('lines'); lines.get(1).set('with', T(['watch'])); lines.get(1).set('green', green); lines.get(2).set('toward', 'card')
    assert one(e.get('lines')(s.pages, hide)) and not one(e.get('away')('watch')); e.get('map')(); assert 'off list-watch' not in s.log
    green.set('part', 1); assert one(e.get('lines')(s.pages, hide)) and one(e.get('away')('watch')); e.get('map')(); assert 'off list-watch' in s.log
    green.set('part', 0.5); s.log.clear(); assert one(e.get('lines')(s.pages, hide)); e.get('map')(); assert s.log == [('back', ['watch:2']), 'mini'] and vals(e.get('aside')) == []
def test_before_the_map_is_there():
    e = load('leonidacollectibles_extras'); e.get('lines')(T(), T(complete=False, hide_extras=True)); e.get('map')()
def test_keys():   # the rows of the menu's own keys: behind the other shortcuts, each with the choice it starts with
    b = load('leonidacollectibles_binds'); l = T([T(id='a'), T(id='icons_pad'), T(id='size')]); b.get('add')(l); r = vals(l); ids = [x.get('id') for x in r]
    assert ids[:4] == ['a', 'icons_pad', 'extra_key', 'extra_pad'] and ids[-1] == 'size' and len(ids) == 31 and 'map_list_pad' in ids
    start = {x.get('id'): x.get('start') for x in r[2:-1]}; assert start == dict(extra_key='F', extra_pad='LS', sort_key='Y', sort_pad='Y', alt_key='SPACE', alt_pad='X', map_key='M', map_list_pad='LT', show_key='V', show_pad='View', sets_key='G', sets_pad='RS', reveal_key='R', reveal_pad='RS', code_key='C', code_pad='LS', copy_key='L', copy_pad='RS', left_key='Q', right_key='E', tele_key='T', tele_pad='X', flip_key='N', flip_pad='X', card_code_key='C', card_code_pad='LS', teleport_key='T', teleport_pad='RT')
    for x in r[2:-1]: c = [vals(q) for q in vals(x.get('choices'))]; assert x.get('start') in [q[0] for q in c] and c[-1] == ['off', 'Off'] and (x.get('spoils') is True) == x.get('id').startswith('tele') and len(c) == (18 if x.get('id').endswith('key') else 6 if x.get('id') in ('flip_pad', 'card_code_pad') else 8), x.get('id')

if __name__ == '__main__':
    bad = 0
    for name, f in list(globals().items()):
        if name.startswith('test_') and callable(f):
            try: f(); print('ok  ', name)
            except Exception as e: bad += 1; print('FAIL', name, type(e).__name__, str(e)[:600])
    sys.exit(bad > 0)
