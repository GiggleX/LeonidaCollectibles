"""How each list is counted: the game's number, the ticks, and a cause only where the numbers prove it. usage: test_counts.py"""
import re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_wide import LIB, T, base, load, one, vals
fmt = base()['string'].get('format')
def world(cats, read=(), ticked=(), gangs=0):
    w = T(); found = T(); m = load('completionist_counts')
    for id_, (n, all_, more) in cats.items():
        spots = [T(id=f'{id_}-{i}', names=T([1]), **more.get('spot', {})) for i in range(all_)]; [found.set(s.get('id'), True) for s in spots[:n]]
        w.set(id_, T(id=id_, spots=T(spots), found=n, total=all_, **{k: v for k, v in more.items() if k != 'spot'}))
    m.get('use')(T(lists=w, found=found, ticked=T(**{t: True for t in ticked}), linked=load('completionist_linked'), L=lambda s: s, F=lambda f, *a: fmt(f, *a), read=lambda i: i in read, key=lambda: 'Space', gangs=lambda: gangs))
    def ask(name, cat, raw=None, **k):
        m.get('tick')(5); c = one(m.get('of')(T(name=name, cat=cat, raw=raw, **k))); return c and {a: b for a, b in c.d.items()}
    return ask, w
def test_totals():
    ask, _ = world({'flamingo': (67, 125, dict(live=T([1]), seen=70))}, read=['flamingo']); c = ask('Flamingos', 'flamingo', 70, pct='x', of=100)
    assert (c['game'], c['mod'], c['line'], c['odd']) == ('70', '67', '3 ticks are missing', True) and 'only gives a total' in c['why'] and 'Space' in c['todo'], c
    ask, _ = world({'flamingo': (70, 125, dict(live=T([1]), seen=70))}, read=['flamingo']); c = ask('Flamingos', 'flamingo', 70, pct='x', of=100); assert c['same'] and not c.get('odd') and "doesn't say which" in c['why']
    ask, _ = world({'race': (0, 17, {})}); c = ask('Races Won', 'race', 13, pct='x', of=30); assert c['line'] == '13 ticks are missing' and "doesn't tick itself" in c['why']
def test_proved():
    ask, w = world({'animal': (62, 226, {}), 'fish': (5, 35, {})}, read=['animal', 'fish']); c = ask('Animals', 'animal', 67, stat=T()); assert 'kinds of fish you caught: 5' in c['why'], c
    w.get('fish').set('found', 4); c = ask('Animals', 'animal', 67, stat=T()); assert c['why'] == "The cause isn't known yet."
    ask, _ = world({'gang': (20, 39, {})}, read=['gang'], gangs=1); assert '1 of yours' in ask('Gang Operations', 'gang', 21, stat=T())['why']
    ask, _ = world({'gang': (20, 39, {})}, read=['gang'], gangs=0); assert ask('Gang Operations', 'gang', 21, stat=T())['why'] == "The cause isn't known yet."
    ask, _ = world({'variant': (56, 130, {})}, read=['variant']); c = ask('Weapon Variants', 'variant', 20, stat=T()); assert c['line'] == '36 ticks too many' and 'you carry' in c['why']
    ask, _ = world({'vehicle': (192, 282, {})}, read=['vehicle']); assert ask('Vehicles', 'vehicle', 195, stat=T())['why'] == "The cause isn't known yet."
    ask, _ = world({'weapon': (3, 9, {})}, read=['weapon'], ticked=['weapon-1']); assert 'made by hand' in ask('Weapons', 'weapon', 2, stat=T())['why']
    ask, w = world({'standout': (8, 10, {})}, read=['standout']); assert "isn't known" in ask('Standout Vehicles', 'standout', 9, stat=T())['why']
    w.get('standout').get('spots').get(10).set('names', None); assert "can't tell 1 of" in ask('Standout Vehicles', 'standout', 9, stat=T())['why']
def test_units():
    m3 = T([1, 2, 3]); ask, w = world({'drone': (4, 14, dict(spot=dict(marks=m3)))}, read=['drone']); w.get('drone').get('spots').get(5).set('marks_n', 2); c = ask('Drone Trials', 'drone', 14, stat=T()); assert c['same'] and c['mod'] == '14', c
    ask, w = world({'sit': (5, 10, {})}, read=['sit']); w.get('sit').get('spots').get(6).set('left', 'Jason still has to.'); assert ask('Meditation Spots', 'sit', 11, stat=T())['same']
    ask, _ = world({'card': (269, 480, {})}, read=['card']); c = ask('Trading Cards', 'card', 0, pct='x', of=15); assert vals(c['units']) == ['sets', 'cards'] and not c.get('odd')
    ask, _ = world({n: (1, 9, {}) for n in ('jump', 'base', 'bridge', 'knife')}, read=['jump', 'base', 'bridge', 'knife']); assert ask('Stunts', None, 4, sum=T(['jump', 'base', 'bridge', 'knife']), stat=T())['same']
def test_none():
    ask, w = world({'egg': (0, 68, {}), 'art': (39, 112, {})}, read=['art']); c = ask('Secrets', 'egg'); assert (c['game'], c['line']) == ('No count', 'You tick this list yourself') and not c.get('odd')
    assert ask('Ahol Street Art', 'art')['line'] == 'These tick themselves'; w.get('art').set('waiting', True); assert ask('Ahol Street Art', 'art')['mod'] == 'Not read yet'
    c = ask('Marked Bills', None, 52000, money=True); assert (c['game'], c['mod'], c['line']) == ('$52k', 'No list', 'Only a total')
    ask, _ = world({'hoop': (3, 100, dict(live=T([1])))}, read=['hoop']); c = ask('Hoops', 'hoop', None, stat=T()); assert c['game'] == 'Not read yet' and not c.get('odd')
    assert ask('Change', None, set=T()) is None
def test_words():   # every text is in the table of translations
    s = (LIB / 'completionist_counts.luau').read_text(encoding='utf-8'); have = {l.split('\t')[0] for l in (LIB.parents[1] / 'tools/new_words.tsv').read_text(encoding='utf-8').split('\n')}
    said = [x for x in re.findall(r'"((?:[^"\\]|\\.)*)"', re.sub(r'--[^\n]*', '', s)) if ' ' in x or x in ('opponents', 'tables')]; missing = [x for x in said if x not in have and x not in ('Fishing Spots', 'Magazines & Books', 'Vaults Hit')]; assert not missing, missing
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f): f(); print('ok  ', n)
