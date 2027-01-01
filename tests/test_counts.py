"""How each list is counted: the game's number, the ticks, and a cause only where the numbers prove it. usage: test_counts.py"""
import re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_wide import LIB, T, base, load, one, vals
fmt = base()['string'].get('format')
def world(cats, read=(), ticked=(), gangs=0, odd=()):
    w = T(); found = T(); m = load('leonidacollectibles_counts')
    for id_, (n, all_, more) in cats.items():
        spots = [T(id=f'{id_}-{i}', names=T([1]), **more.get('spot', {})) for i in range(all_)]; [found.set(s.get('id'), True) for s in spots[:n]]
        w.set(id_, T(id=id_, spots=T(spots), found=n, total=all_, **{k: v for k, v in more.items() if k != 'spot'}))
    m.get('use')(T(lists=w, found=found, ticked=T(**{t: True for t in ticked}), linked=load('leonidacollectibles_linked'), L=lambda s: s, F=lambda f, *a: fmt(f, *a), read=lambda i: i in read, recorded=lambda s: s.get('key') is not None, odd=lambda i: T([i]) if i in odd else None, key=lambda: 'Space', gangs=lambda: gangs))
    def ask(name, cat, raw=None, **k):
        m.get('tick')(5); c = one(m.get('of')(T(name=name, cat=cat, raw=raw, **k))); return c and {a: b for a, b in c.d.items()}
    return ask, w
def test_totals():
    ask, _ = world({'meteorite': (67, 125, dict(live=T([1]), seen=70))}, read=['meteorite']); c = ask('Meteorites', 'meteorite', 70, pct='x', of=100)
    assert (c['game'], c['mod'], c['line'], c['odd']) == ('70', '67', '3 not marked as collected yet', True) and 'only gives a total' in c['why'] and 'Space' in c['todo'], c
    ask, _ = world({'meteorite': (70, 125, dict(live=T([1]), seen=70))}, read=['meteorite']); c = ask('Meteorites', 'meteorite', 70, pct='x', of=100); assert c['same'] and not c.get('odd') and "doesn't say which" in c['why']
    ask, w = world({'race': (10, 40, {})}, read=['race']); c = ask('Races Won', 'race', 13, pct='x', of=30); assert c['line'] == '3 not marked as collected yet' and "isn't known" in c['why']
    ask, w = world({'race': (10, 40, {})}, read=['race'], odd=['race']); c = ask('Races Won', 'race', 13, pct='x', of=30); assert 'only marks these while' in c['why'] and 'Space' in c['todo']
def test_codes():   # lists whose codes are used
    ask, _ = world({'flamingo': (72, 125, dict(live=T([1]), seen=72, spot=dict(key=1)))}, read=['flamingo']); c = ask('Flamingos', 'flamingo', 72, pct='x', of=100); assert c['same'] and 'for each one' in c['why'], c
    ask, _ = world({'meteorite': (2, 311, dict(live=T([1]), seen=3, proof=True))}, read=['meteorite']); c = ask('Meteorites', 'meteorite'); assert "can't read 309 of these" in c['why'], c
    ask, _ = world({'meteorite': (2, 311, dict(live=T([1]), seen=3, proof=True, spot=dict(key=1)))}, read=['meteorite']); assert "isn't known" in ask('Meteorites', 'meteorite')['why']
    ask, _ = world({'scoop': (3, 309, {}), 'garage': (3, 21, {})}); c = ask('SCOOP Containers', 'scoop'); assert c['line'] == 'New ones are marked automatically' and 'from before' in c['why'] and 'Space' in c['todo'], c
    assert ask('Garages', 'garage')['line'] == 'You mark these entries yourself'
    ask, _ = world({'wyman': (4, 15, {}), 'garage': (3, 21, dict(sure=True, spot=dict(key=1))), 'dive': (6, 8, dict(sure=True))}, read=['wyman', 'garage', 'dive']); c = ask('Garages', 'garage'); assert (c['game'], c['mod'], c['same']) == ('3', '3', True) and 'one by one' in c['why'] and ask("Kenton's Dive Sites", 'dive')['game'] == '6'
    ask, _ = world({'wyman': (3, 15, dict(parts=10))}, read=['wyman']); c = ask("Wyman's Cars", 'wyman'); assert (c['game'], c['mod'], c['line']) == ('10', '3', 'Some are marked automatically') and 'locations of a car' in c['why'] and not c.get('same'), c   # its places by car, the ticks only once a car is complete
    ask, _ = world({'garage': (5, 21, dict(sure=True, spot=dict(key=1)))}, read=['garage'], ticked=['garage-1', 'garage-2']); c = ask('Garages', 'garage'); assert (c['game'], c['mod'], c['line']) == ('3', '5', 'You marked some yourself') and c['why'].startswith('You marked 2 of them'), c
def test_twice():   # one find that the game counts as two
    both = T(); both.set(7, True); ask, _ = world({'meteorite': (1, 1, dict(live=T([1]), seen=2, proof=True, twice=both, spot=dict(key=7)))}, read=['meteorite']); c = ask('Meteorites', 'meteorite'); assert c['same'] and c['mod'] == '2', c
def test_apart():   # the total also has meteorites that no entry stands for: 303 codes, 6 of them without a place, 10 more without a code
    more = lambda k: dict(live=T([1]), seen=311, proof=True, apart=k)
    ask, _ = world({'meteorite': (296, 310, more(16))}, read=['meteorite']); c = ask('Meteorites', 'meteorite'); assert c['line'] == '15 not marked as collected yet' and "can't read 14 of these" in c['why'], c
    ask, _ = world({'meteorite': (296, 310, more(0))}, read=['meteorite']); assert "isn't known" in ask('Meteorites', 'meteorite')['why']
def test_proved():
    ask, w = world({'animal': (62, 226, {}), 'fish': (5, 35, {})}, read=['animal', 'fish']); c = ask('Animals', 'animal', 67, stat=T()); assert c['same'] and not c.get('odd') and '62 animals and 5 fish' in c['why'], c
    w.get('fish').set('found', 4); c = ask('Animals', 'animal', 67, stat=T()); assert c['why'] == "The cause isn't known yet."
    ask, _ = world({'gang': (20, 39, {})}, read=['gang'], gangs=1); assert '1 of yours' in ask('Gang Operations', 'gang', 21, stat=T())['why']
    ask, _ = world({'gang': (20, 39, {})}, read=['gang'], gangs=0); assert ask('Gang Operations', 'gang', 21, stat=T())['why'] == "The cause isn't known yet."
    ask, _ = world({'variant': (56, 130, {})}, read=['variant']); c = ask('Weapon Variants', 'variant'); assert (c['game'], c['mod'], c['line']) == ('56', '56', 'Both counts match') and 'Collections' in c['why'] and not c.get('odd') and not c.get('todo'), c
    ask, _ = world({'vehicle': (192, 282, {})}, read=['vehicle']); assert ask('Vehicles', 'vehicle', 195, stat=T())['why'] == "The cause isn't known yet."
    ask, _ = world({'weapon': (3, 9, {})}, read=['weapon'], ticked=['weapon-1']); assert 'yourself' in ask('Weapons', 'weapon', 2, stat=T())['why']
    ask, w = world({'standout': (8, 10, {})}, read=['standout']); assert "isn't known" in ask('Standout Vehicles', 'standout', 9, stat=T())['why']
    w.get('standout').get('spots').get(10).set('names', None); assert "can't tell 1 of" in ask('Standout Vehicles', 'standout', 9, stat=T())['why']
def test_stickups():
    ask, w = world({'stickup': (7, 91, dict(sure=True)), 'drivethru': (2, 16, dict(sure=True))}, read=['stickup', 'drivethru']); c = ask('Stick Ups', 'stickup', 9, pct='x', of=50); assert c['same'] and not c.get('odd') and '7 stick ups and 2 drive-throughs' in c['why'], c
    assert ask('Stick Ups', 'stickup', 7, pct='x', of=50)['same'] and ask('Stick Ups', 'stickup', 11, pct='x', of=50)['line'] == '2 not marked as collected yet' and ask('Stick Ups', 'stickup', 8, pct='x', of=50)['line'] == '1 not marked as collected yet'   # drive-throughs are only taken off when the game's number has room for them
    c = ask('Drive-Throughs', 'drivethru'); assert (c['game'], c['same']) == ('2', True) and not c.get('todo')
def test_units():
    m3 = T([1, 2, 3]); ask, w = world({'drone': (4, 14, dict(spot=dict(marks=m3)))}, read=['drone']); w.get('drone').get('spots').get(5).set('marks_n', 2); c = ask('Drone Trials', 'drone', 14, stat=T()); assert c['same'] and c['mod'] == '14', c
    ask, w = world({'sit': (5, 10, {})}, read=['sit']); [w.get('sit').get('spots').get(i).set('both', True) for i in (1, 2, 3, 4, 5, 6)]; w.get('sit').get('spots').get(6).set('left', 'Jason still has to.'); assert ask('Meditation Spots', 'sit', 11, stat=T())['same']; w.get('sit').get('spots').get(6).set('left', None); w.get('sit').get('spots').get(5).set('both', None); assert ask('Meditation Spots', 'sit', 9, stat=T())['same']   # one of the five counts once
    ask, _ = world({'card': (269, 480, {})}, read=['card']); c = ask('Trading Cards', 'card', 0, pct='x', of=15); assert vals(c['units']) == ['sets', 'cards'] and not c.get('odd')
    ask, _ = world({n: (1, 9, {}) for n in ('jump', 'base', 'bridge', 'knife')}, read=['jump', 'base', 'bridge', 'knife']); assert ask('Stunts', None, 4, sum=T(['jump', 'base', 'bridge', 'knife']), stat=T())['same']
def test_none():
    ask, w = world({'egg': (0, 68, {}), 'art': (39, 112, {})}, read=['art']); c = ask('Secrets', 'egg'); assert (c['game'], c['line']) == ('No count', 'You mark these entries yourself') and not c.get('odd')
    ask, w = world({'egg': (20, 68, dict(sure=True))}, read=['egg']); c = ask('Secrets', 'egg'); assert c['game'] == 'No count' and c['line'] != 'You marked some yourself' and not c.get('odd'), c   # one of them is read, the others are marked by hand
    ask, w = world({'event': (37, 136, dict(met=True))}, read=['event']); c = ask('Random Events', 'event'); assert c['game'] == 'No count' and c['line'] != 'You marked some yourself' and not c.get('odd'), c
    ask, w = world({'egg': (0, 68, {}), 'art': (39, 112, {})}, read=['art'])
    assert ask('Ahol Street Art', 'art')['game'] == '39'; w.get('art').set('waiting', True); assert ask('Ahol Street Art', 'art')['mod'] == 'Not read yet'
    c = ask('Marked Bills', None, 52000, money=True); assert (c['game'], c['mod'], c['line']) == ('$52k', 'No entries', 'Only a total')
    ask, _ = world({'hoop': (3, 100, dict(live=T([1])))}, read=['hoop']); c = ask('Hoops', 'hoop', None, stat=T()); assert c['game'] == 'Not read yet' and not c.get('odd')
    assert ask('Change', None, set=T()) is None
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'tools')); import texts as TEXTS
def test_words():   # every text is in the table of translations
    s = (LIB / 'leonidacollectibles_counts.luau').read_text(encoding='utf-8'); have = set(TEXTS.language('de'))
    said = [x for x in re.findall(r'"((?:[^"\\]|\\.)*)"', re.sub(r'--[^\n]*', '', s)) if ' ' in x or x in ('decks', 'animals')]; missing = [x for x in said if x not in have and x not in ('Fishing Spots', 'Magazines & Books', 'Vaults Hit')]; assert not missing, missing
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_') and callable(f): f(); print('ok  ', n)
