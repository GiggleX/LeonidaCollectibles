"""Linked spots, the Completionist page and the missions (leonidacollectibles_linked, _whole, _missions), without the game."""
import re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); sys.dont_write_bytecode = True
from test_clothes import base, Lua, T, one, LIB
def remove(t, i=None):
    n = t.n(); i = n if i is None else int(i); v = t.get(i)
    for k in range(i, n): t.set(k, t.get(k + 1))
    t.set(n, None); return v
def D(d):
    t = T(); t.d.update(d); return t
def load(name, **more):
    from test_wide import base as wide_base
    G = base(); G['math'] = T(floor=__import__('math').floor, min=min, max=max); W = wide_base(); G['table'].set('sort', W['table'].get('sort')); G['string'].set('match', W['string'].get('match')); G['string'].set('gmatch', W['string'].get('gmatch')); G['table'].set('remove', remove); G['string'].set('gsub', lambda s, p, r: [__import__('re').sub(p.replace('%d', r'\d').replace('%(', r'\(').replace('%)', r'\)'), r, s), 1]); G['string'].set('find', lambda s, p, i=1, plain=None: [s.find(p, int(i) - 1) + 1, s.find(p, int(i) - 1) + len(p)] if s.find(p, int(i) - 1) >= 0 else [None]); G['table'].set('clone', lambda t: D(t.d)); G.update(more); G['require'] = lambda n: load(n, **more)
    return one(Lua(G).run((LIB / f'{name}.luau').read_text(encoding='utf-8'), name))
arr = lambda l: T(list(l)); vals = lambda t: [t.get(i) for i in range(1, t.n() + 1)]
VR = ['watch--2591-4100', 'watch--6632-67', 'watch--1937--5433', 'watch--6742-22']
def test_groups():
    m = load('leonidacollectibles_linked'); found = T(); found.set(VR[2], True); found.set('watch-652-1151', True); m.get('spread')(found)
    assert all(found.get(i) is True for i in VR) and found.get('watch-2111-1397') is None
    ids = re.findall(r'^\{ "((?:watch|playlist)-[^"]+)"', (LIB / 'leonidacollectibles_activities.luau').read_text(encoding='utf-8'), re.M); extra = [i for i in ids if one(m.get('extra')(i))]
    assert len(ids) == 46 and len([i for i in ids if i[:5] == 'watch' and i not in extra]) == 34 and len([i for i in ids if i[0] == 'p' and i not in extra]) == 2
    assert set(vals(one(m.get('group')(VR[3])))) == set(VR) and one(m.get('group')('watch-652-1151')) is None
    codes = {i: m.get('codes').get(i) for i in ids}; assert len({c for i, c in codes.items() if i[0] == 'w'}) == 34 and len({c for i, c in codes.items() if i[0] == 'p'}) == 7
    old = dict(re.findall(r'^\["(watch-[^"]+)"\] = (0x[0-9a-f]+)', (LIB / 'leonidacollectibles_codes.luau').read_text(encoding='utf-8'), re.M)); assert len(old) == 8 and all(codes[i] == int(c, 16) for i, c in old.items())
def test_a_playlist_in_parts():
    m = load('leonidacollectibles_linked'); S = ['playlist--683-1199', 'playlist--942-1312', 'playlist--1057-1395', 'playlist--1011-1491']; found = T()
    c = lambda i: one(m.get('counts')(i, found))
    for i in S[:3]: found.set(i, True); m.get('spread')(found)
    assert not any(c(i) for i in S) and found.get(S[3]) is None and one(m.get('group')(S[0])) is None and vals(one(m.get('places')(S[0]))) == S
    found.set(S[3], True); assert [c(i) for i in S] == [True, False, False, False]
    found.set('playlist--795-482', True); m.get('spread')(found); assert c('playlist--789-476') and one(m.get('title')('The Vault Radio (poster 2 of 3)')) == 'The Vault Radio' and one(m.get('title')('B&G (Steel)')) == 'B&G (Steel)'
def test_a_list_shows_a_group_once():
    m = load('leonidacollectibles_linked'); l = arr([T(id=i, dist=d) for i, d in zip(VR, (90, 20, 50, 70))] + [T(id='c-1', dist=1)]); m.get('once')(l)
    assert [s.get('id') for s in vals(l)] == [VR[1], 'c-1']
def tabs():   # the pages as they are, each line with a pretend count
    lua = (LIB / 'leonidacollectibles_lines.luau').read_text(encoding='utf-8'); lua = lua[lua.index('return {'):].replace(' :: { any }', ''); return one(Lua(base()).run(lua, 'lines'))
def test_tabs():
    pages = tabs(); home = {}
    for p in vals(pages):
        g = [l.get('group') or 0 for l in vals(p.get('lines'))]; assert g == sorted(g), p.get('name')   # the parts of a page stand together
        for l in vals(p.get('lines')):
            assert l.get('name') not in home, l.get('name'); home[l.get('name')] = p.get('name'); assert (l.get('pct') is not None) == (l.get('group') == 1 and not l.get('misc')), l.get('name'); assert l.get('group') in (1, 2, 3) and (l.get('group') != 3 or l.get('misc') is True and l.get('more') is True) and (l.get('misc') is not True or l.get('group') == 3 or l.get('tag') == 'Extras'), l.get('name')
    assert [p.get('name') for p in vals(pages)] == ['Story & Tasks', 'Crime', 'Activities', 'Vehicles & Weapons', 'Nature & Sea', 'Collectibles', 'Events & Secrets', 'Shops & Services'] and len(home) == 5 + 19 + 14 + 7 + 11 + 14 + 4 + 6, len(home)
def test_two_counts():
    m = load('leonidacollectibles_whole'); L = lambda n, of, **k: T(found=n, total=of, waiting=False, **k); lists = T(race=L(9, 28), card=L(336, 480), watch=L(9, 34), jump=L(50, 120), base=L(5, 60), vehicle=L(214, 282), arcade=L(0, 4), art=L(0, 10, )); lists.get('art').set('waiting', True)
    lua = T(name='Clothing'); m.get('use')(T(lists=lists, found=T(a=True), read=lambda i: i != 'arcade', missed=T(spots=arr([T(id='a'), T(id='b')]), gone=lambda s: False), trophies=T(done=1, page=T(lines=arr([1, 2, 3, 4]))), clothes=T(sum=lambda who: [10, 40, who == 'L'])))
    def line(**k): l = T(**k); m.get('line')(l); f = lambda c: c and (c.get('n'), c.get('of'), round(c.get('part'), 3)); return l, f(l.get('green')), f(l.get('gold'))
    assert line(pct='x', of=30, raw=9, share=30.0, cat='race')[1:] == ((9, 30, .3), (9, 30, .3))   # fewer places than 100% asks for: its count for both
    assert line(pct='x', of=15, raw=4, share=26.7, cat='card', units=arr(['sets', 'cards']))[1:] == ((4, 15, .267), (336, 480, .7))
    assert line(pct='x', of=200, raw=214, share=100.0, cat='vehicle')[1:] == ((200, 200, 1), (214, 282, .759))
    assert line(cat='watch')[1:] == (None, (9, 34, .265)) and line(pct='x', of=4, raw=2, share=50.0, cat='arcade')[1:] == ((2, 4, .5), (2, 4, .5))
    s, g, o = line(pct='x', of=300, raw=60, share=20.0, sum=arr(['jump', 'base'])); assert g == (60, 300, .2) and o == (60, 180, .333)
    assert line(set=T())[1:] == (None, None) and line(fixed=True)[1:] == (None, None) and line(cat='art')[0].get('gold').get('known') is False
    a, b = line(pct='x', of=4, raw=2, share=50.0, cat='arcade')[0], line(cat='watch')[0]; p = T(name='X', tab=True, lines=arr([a, b])); green, gold = m.get('page')(p); assert green == .5 and abs(gold - (.5 + 9 / 34) / 2) < 1e-9
    c = line(cat='watch', misc=True); assert c[1:] == (None, None) and c[0].get('value') == '34'; both = T(name='X', tab=True, lines=arr([a, b, c[0]])); assert m.get('page')(both) == [green, gold] and one(m.get('part')(arr([both]))) == one(m.get('part')(arr([p])))   # Misc counts nowhere
    more = [T(name=n, lines=T()) for n in ('Missables', 'Trophies', 'Clothing')]; assert [m.get('page')(x)[1] for x in more] == [.5, .25, .125]
    assert abs(one(m.get('part')(arr([p] + more))) - (.5 + 9 / 34 + .5 + .25 + .25) / 6) < 1e-9
def test_card_line():   # a card on the map counts like the line in the menu
    m = load('leonidacollectibles_whole'); c = lambda n, of: T(n=n, of=of, part=n / of, known=True); L = lambda x: x; short = lambda l, k: '%d/%d' % (k.get('n'), k.get('of'))
    def card(all_, hidden=False, *more, **k): r = one(m.get('card')(T(name='X', **k), all_, hidden, L, short, *more)); return r and (r.get('text'), r.get('gold'), r.get('done'), r.get('enough'))
    both = dict(green=c(70, 100), gold=c(70, 125)); assert card(True, **both) == ('70/125', True, False, False) and card(False, **both) == ('70/100', False, False, False) == card(False, True, **both)
    full = dict(green=c(100, 100), gold=c(100, 125)); assert card(True, **full) == ('100/125', True, False, True) and card(False, **full)[1:3] == (False, True)
    extra = dict(gold=c(9, 34)); assert card(False, **extra) == ('9/34', True, False, False) and card(False, True, **extra) is None and card(True, True, 'Set', 3.0, 3.0, **both)[2] is True and card(False) is None
def test_missables_off():
    m = load('leonidacollectibles_whole'); off = T(missables=False); m.get('use')(T(set=off, missed=T(spots=arr([T(id='a')]), gone=lambda s: False), found=T(), trophies=T(done=1, page=T(lines=arr([1])))))
    p = arr([T(name='Missables', lines=T()), T(name='Trophies', lines=T())]); assert one(m.get('part')(p)) == 1; off.set('missables', True); assert one(m.get('part')(p)) == .5
def missions(done=(), marks=()):
    m = load('leonidacollectibles_missions'); found, setting = T(), T(titles=False, story=True)
    m.get('use')(T(found=found, set=setting, F=lambda t, n: t % n, read=lambda b, q, c: 1 if c in done else 0, task=lambda c: c in marks)); m.get('look')(); return m, found, setting
def rows(m, cat, view): r = T(); m.get('rows')(m.get(cat), view, r); return vals(r)
def test_missions():
    m, found, setting = missions(done=(0x62131f35, 0x03da4607), marks=(0x028f9e1c, 0x03da4607)); s, t = m.get('story'), m.get('tasks')
    assert s.get('found') == 2 and t.get('found') == 1 and s.get('total') == s.get('spots').n() >= 90, (s.get('found'), t.get('found'))
    r = rows(m, 'story', 3); assert (r[0].get('head'), r[0].get('name'), r[0].get('value')[:2]) == (True, 'Chapter 1', '2/') and r[1].get('name') == 'Prologue' and r[3].get('name') == 'Story mission 3'
    real = {x.get('real') for x in vals(s.get('spots')) + vals(t.get('spots')) if not found.get(x.get('id'))}
    for cat in ('story', 'tasks'):
        for x in rows(m, cat, 3): assert found.get(x.get('id')) or x.get('head') or not any(w in str(x.get(k)) for w in real for k in ('name', 'note', 'tag')), x.get('name')   # nothing given away
    m.get('reveal')(r[3]); assert rows(m, 'story', 1)[1].get('name') == 'Story mission 3'   # the first press only asks
    m.get('reveal')(r[3]); r = rows(m, 'story', 1); assert r[1].get('name') == r[1].get('real') == 'Gear Up' and r[2].get('name') == 'Story mission 4'
    m.get('reveal')(r[1]); assert rows(m, 'story', 1)[1].get('name') == 'Story mission 3'; setting.set('titles', True); assert rows(m, 'story', 1)[2].get('name') == 'Just a Scratch'
    assert [x.get('name') for x in rows(m, 'story', 2) if not x.get('head')] == ['Prologue', 'Gone Fishing']
def test_names_on_other_pages():
    m, _, setting = missions(done=(0x03da4607,)); f = lambda s: one(m.get('mask')(s)); g = lambda s: one(m.get('name')(s))
    assert f('After Gone Fishing, not Slam Dunk or Slam Dunk.') == 'After Gone Fishing, not Story mission 32 or Story mission 32.' and f('In Ocean Beach.') == 'In Ocean Beach.' and g('Slam Dunk') == 'Story mission 32' and g('Gone Fishing') == 'Gone Fishing' and g('nobody') == 'nobody'
    setting.set('titles', True); assert f('Slam Dunk') == 'Slam Dunk'
def test_texts_have_a_mission():
    t = (LIB / 'leonidacollectibles_mission_text.luau').read_text(encoding='utf-8'); m, _, _ = missions(); names = {x.get('real') for c in ('story', 'tasks') for x in vals(m.get(c).get('spots'))}
    got = re.findall(r'^    \["((?:[^"\\]|\\.)+)"\] = "', t, re.M); assert set(got) <= names, set(got) - names; print('     ', len(got), 'of', len(names), 'described')
if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_') and f.__module__ == '__main__': f(); print('ok  ', n)
