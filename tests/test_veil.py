"""leonidacollectibles_veil: editions, tools and cheats the player does not have. Run: python -X utf8 -I tests/test_veil.py"""
import re, sys
from pathlib import Path
sys.dont_write_bytecode = True; HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
import test_wide as W
T, load, vals = W.T, W.load, W.vals
LIB = HERE.parent / 'scripts/lib'; ULT, PACK, PLUS, STORY = 0xb8b5876a, 0x8afa2756, 0x01bad7d5, 0xca39875f
one = lambda x: x[0] if isinstance(x, list) else x
def world(**setting):
    v = load('leonidacollectibles_veil'); at = [0]; found = T(); lists = T()
    def cat(id, ids):
        spots = []
        for i in ids: spots.append(T([at[0] * 16.0], id=i)); at[0] += 1
        c = T(id=id, spots=T(spots), total=float(len(ids))); [s.set('cat', c) for s in spots]; lists.set(id, c)
    cat('standout', ['k-a', 'k-fbc312fd', 'm-stanier55', 'k-fdc63d86']); cat('variant', ['k-b', 'k-599a84fe']); cat('garage', ['garage-1', 'garage--3989--3006']); cat('wyman', ['w-1', 'w-2'])
    cat('equipment', ['equip-cut-off-tool', 'equip-dye-pack-jammer']); cat('cheat', ['cheat-93c167e8', 'cheat-731194da'])
    v.get('use')(T(set=T(**setting), found=found, lists=lists)); return v, lists, found
ids = lambda l, c: [s.get('id') for s in vals(l.get(c).get('spots'))]
def look(v, *on): r = one(v.get('look')(None if on == (None,) else lambda i: int(i) in on)); return None if r is None else sorted(r.d if hasattr(r, 'd') else [k for k in r.keys()])
def test_nothing_known():
    v, l, _ = world(); v.get('look')(None)
    assert ids(l, 'standout') == ['k-a'] and ids(l, 'variant') == ['k-b'] and ids(l, 'garage') == ['garage-1'] and ids(l, 'wyman') == ids(l, 'equipment') == ids(l, 'cheat') == []
    assert l.get('standout').get('total') == 1 and l.get('variant').get('total') == 1 and l.get('equipment').get('total') == 2 and one(v.get('away')('wyman')) and one(v.get('gone')('x-buggy')) and not one(v.get('gone')('x-luchador'))
    assert vals(l.get('standout').get('off')) == [1, 2, 3] and len(vals(l.get('standout').get('every'))) == 4
def test_editions_one_by_one():
    v, l, _ = world(); look(v)
    for on, want in (((ULT,), ['k-a', 'k-fbc312fd']), ((PACK,), ['k-a', 'm-stanier55']), ((PLUS,), ['k-a', 'k-fdc63d86']), ((ULT, PACK, PLUS), ['k-a', 'k-fbc312fd', 'm-stanier55', 'k-fdc63d86'])):
        assert look(v, *on) is not None and ids(l, 'standout') == want and l.get('standout').get('total') == len(want) and one(v.get('away')('wyman')) == (ULT not in on), on
        assert look(v, *on) is None   # nothing new: nothing is drawn again
    assert l.get('standout').get('spots') is l.get('standout').get('every') and l.get('standout').get('off') is None and ids(l, 'wyman') == ['w-1', 'w-2'] and not one(v.get('gone')('x-buggy'))
def test_shown_anyway():   # they show, say why they can't be collected, and count for nothing
    v, l, found = world(others=True); look(v); s = l.get('standout')
    assert ids(l, 'standout') == ['k-a', 'k-fbc312fd', 'm-stanier55', 'k-fdc63d86'] and s.get('total') == 1 and vals(s.get('off')) == [1, 2, 3] and l.get('garage').get('total') == 1
    need = lambda *a: one(v.get('need')(*a)); assert 'Ultimate Edition' in need('k-fbc312fd', 'standout') and 'Vintage Vice City Pack' in need('m-stanier55') and 'GTA+' in need('garage--671-1386') and 'Ultimate' in need('w-1', 'wyman') and need('k-a', 'standout') is None
    assert not one(v.get('away')('wyman')) and not one(v.get('owns')('wyman')) and not one(v.get('gone')('x-buggy')) and need('x-buggy'); assert l.get('wyman').get('total') == 2
    look(v, ULT); assert need('k-fbc312fd', 'standout') is None and one(v.get('owns')('wyman')) and s.get('total') == 2
def test_tools():
    v, l, found = world(); look(v); m = lambda t: one(v.get('mask')(t))
    assert m('Open it with the Cut-Off Tool. Random contents.') == 'Open it with a tool that you get later. Random contents.' and m('A wooden SCOOP crate: break it open, no Cut-Off Tool needed.') == 'A wooden SCOOP crate: break it open, no tool needed.'
    assert one(v.get('warn')('payday')) == "You can't do Payday Loan Jobs yet: you need a tool that you get later." and one(v.get('warn')('safe')) is None
    found.set('equip-cut-off-tool', True); [found.set(s.get(1), True) for s in vals(l.get('equipment').get('every')) if s.get('id') == 'equip-cut-off-tool']
    assert look(v) == ['equipment'] and ids(l, 'equipment') == ['equip-cut-off-tool'] and l.get('equipment').get('total') == 2 and m('the Cut-Off Tool') == 'the Cut-Off Tool'
    found.set('equip-dye-pack-jammer', True); assert one(v.get('warn')('payday')) is None
    v, l, _ = world(gear=True); look(v); assert len(ids(l, 'equipment')) == 2 and 'Dye Pack Jammer' in one(v.get('warn')('bank')) and one(v.get('mask')('the metal detector')) == 'the metal detector'
    l.get('equipment').set('waiting', True); assert one(v.get('warn')('bank')) is None   # not read yet: no warning
def test_cheats():
    v, l, found = world(); look(v); n = v.get('CHEATS').get('cheat-93c167e8'); v.get('cheats')(lambda i: i == n); assert found.get('cheat-93c167e8') is True and found.get('cheat-731194da') is None
    found.set(l.get('cheat').get('every').get(1).get(1), True); look(v); assert ids(l, 'cheat') == [] and len(vals(l.get('cheat').get('off'))) == 2   # the story is not finished
    assert look(v, STORY) == ['cheat'] and ids(l, 'cheat') == ['cheat-93c167e8'] and l.get('cheat').get('total') == 2
    v, l, _ = world(cheats=True); look(v); assert len(ids(l, 'cheat')) == 2
def test_no_text_names_a_tool():   # every text in the mod, with nothing unlocked
    v, _, _ = world(); look(v); m = lambda t: one(v.get('mask')(t)); words = re.compile('|'.join(w for t in vals(v.get('TOOLS')) for w in vals(t.get(2))), re.I); bad = []
    n = 0
    for f in sorted((HERE.parent / 'translations/en').glob('*.txt')):
        for line in f.read_text(encoding='utf-8').splitlines():
            t = line.split(' =')[0]
            if line[:1] == '#' or not words.search(t) or f.name == 'places.txt' or 'you need the Dye Pack Jammer' in t: continue
            n += 1; got = m(t)
            if words.search(got): bad.append(got)
    for f in ('cards1', 'cards2', 'cards3', 'hints', 'lines', 'trophies', 'details', 'neutral', 'missables'):
        for t in re.split(r'\\n|\n', (LIB / f'leonidacollectibles_{f}.luau').read_text(encoding='utf-8')):
            if words.search(t):
                n += 1; got = m(t)
                if words.search(got): bad.append(f + ': ' + got[:200])
    assert n > 100 and not bad, (n, bad)
def test_ids_exist():
    v, _, _ = world(); code = ''.join((LIB / f'leonidacollectibles_{f}.luau').read_text(encoding='utf-8') for f in ('lists', 'more', 'data', 'missables', 'extra', 'finds', 'added')); dropped = [l.split('\t')[1] for l in (LIB.parent.parent / 'tools/added_names.tsv').read_text(encoding='utf-8').splitlines() if l.startswith('drop')]; assert dropped
    all_ids = [i for e in vals(v.get('EDITIONS')) for i in vals(e.get('ids'))] + list(re.findall(r'\["(cheat-\w+)"\]', (LIB / 'leonidacollectibles_veil.luau').read_text(encoding='utf-8')))
    assert len(all_ids) == 26 + 62 and not [i for i in all_ids if '"' + i + '"' not in code or i in dropped], [i for i in all_ids if '"' + i + '"' not in code]
if __name__ == '__main__':
    bad = 0
    for name, f in list(globals().items()):
        if name.startswith('test_') and callable(f):
            try: f(); print('ok  ', name)
            except Exception as e: bad += 1; import traceback; print('FAIL', name, traceback.format_exc()[-900:])
    sys.exit(bad > 0)
