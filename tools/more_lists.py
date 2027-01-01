"""For build_mod.py: changes to CompletionistVI's lists. Magazines & Books with the 27 titles of the game, the gang operation that
was missing, and the messages in a bottle. Places of the two added books: GTAVIMap by jeanropke, from Save Garage's map (GPL-3.0);
Backroom Weed Front: the same; bottles: middles of the game's own zones, in the order of their marks. Races, challenges, video games and
arcade machines: tools/races.tsv, challenges.tsv, arcades.tsv."""
import re
from build_proof import rows as tsv, race_id, chal_id, game_id, GAMES
BOTTLES = [(-3141.1, -5948.3, 0.4), (-3739.7, -5873.2, 1.2), (-2839.9, -5462.9, 0.3), (-2547.7, -5092.0, 0.6), (-1977.0, -4653.0, 1.9), (-2869.4, -5641.7, 2.2)]   # marks 01 to 06
def swap(t, a, b):
    assert t.count(a) == 1, (t.count(a), a[:80]); return t.replace(a, b)
def activities(t):   # one name for each title: the place is not part of it
    i = t.index('{ id = "book"'); j = t.index('\n} },', i); part = t[i:j]
    part = re.sub(r'(?m)^(\{ "book[^"]+", [^"]*)"([^"]+)"', lambda m: m[1] + '"' + re.sub(r'\s*\([^)]*\)$', '', m[2]).replace('Drive Shaft', 'DriveShaft') + '"', part)
    part = swap(part, 'name = "Books & Comics", one = "Book", spots', 'name = "Magazines & Books", one = "Book", live = { 0xf00dfd81 }, spots')
    part += '''
{ "book--7302-5185", -7302.0, 5185.0, 10.0, "DriveShaft", note = "In the yellow container beside the railway on Draper Island." },
{ "book--628-1921", -628.2, 1919.0, 2.1, "Special Friends Force", note = "In the magazine rack of the Xero Food Mart in La Perle, beside Ratface." },'''
    names = re.findall(r'(?m)^\{ "book[^"]+", [^"]*"([^"]+)"', part); assert len(names) == 92 and len(set(names)) == 27, (len(names), len(set(names)))
    t = t[:i] + part + t[j:]
    t = swap(t, "Only if you skipped it at Jason's house in chapter 1.", "Only for Jason, so it counts once. It opens in chapter 2 if you skipped the meditation on the balcony in chapter 1, and counts the same.")   # seen in saves: one mark, and the game counts 1 for it
    t = swap(t, "Stone circle on Mount Kalaga. Opens after the others.", "Stone circle on Mount Kalaga. Opens after the others. It counts only once.")
    t = swap(t, '{ "s60b335d5", -6638.0, -6998.0, 0.0,', '{ "s60b335d5", -6638.0, -6998.0, 4.0,')   # no height for the ramp: that of the run-up (stunts.py)
    return places(t)
def places(t):
    """Races, challenges and video games one by one; the arcade machines that can be played."""
    def cut(i): a = t.index('{ id = "%s"' % i); return a, t.index('\n} },', a) + 5
    q = lambda s: '"' + s.replace('"', '\\"') + '"'
    start, out = {}, []
    for r in tsv('races.tsv'):   # one map icon for all that start at the same track: the very same place
        at = ('-6745.7', '2182.7', '20.2') if r[0].startswith('Gellhorn') and not r[2].startswith('Rally') else tuple(r[3:6])
        start[at] = start.get(at, 0) + 1
        note = 'Ten races start here.' if at[0] == '-6745.7' else "It comes with the story. Its own name isn't known." if r[2] == 'Unnamed Race' else 'The name of this one is not certain.' if r[2].endswith('?') else ''
        out.append(f'{{ "{race_id(r)}", {", ".join(at)}, {q(r[2].rstrip("?"))}, set = {q(r[0])}' + (f', note = {q(note)}' if note else '') + ' },')
    assert max(start.values()) == 10 and len(out) == 40
    a, b = cut('race'); t = t[:a] + '{ id = "race", name = "Races", one = "Race", spots = {\n' + '\n'.join(out) + '\n} },' + t[b:]
    out = [f'{{ "{chal_id(r)}", {q(r[1])}, set = {q(r[0])}, note = {q(r[4])} }},' for r in tsv('challenges.tsv')]; assert len(out) == 80
    more = '\n{ id = "challenge", name = "Challenges", one = "Challenge", spots = {\n' + '\n'.join(out) + '\n} },\n{ id = "videogame", name = "Video Games", one = "Video Game", spots = {\n'
    more += '\n'.join(f'{{ "{game_id(c)}", {q(n)}, note = "{"See Arcade Machines for places. Playing it once is enough." if n[0] in "SB" else "No machine with it is known yet. Playing it once is enough."}" }},' for n, c in GAMES) + '\n} },'
    a, b = cut('arcade'); part, said = t[a:b], {}
    for r in tsv('arcades.tsv'):
        note = {'S': 'Street Trash III Dezombifier can be played here.', 'B': 'Probably Bang for Your Buck can be played here.', 'SB': 'Street Trash III Dezombifier can be played here, and probably Bang for Your Buck.'}[r[3]]
        if r[2]: part = part[:-5] + f'\n{{ "arcade-{float(r[0]):.0f}-{float(r[1]):.0f}", {r[0]}, {r[1]}, {r[2]}, note = "{note}" }},' + part[-5:]
        else:
            hit = [m for m in re.finditer(r'(?m)^(\{ "arcade-[^"]+", (-?[\d.]+), (-?[\d.]+), .*?) \},$', part) if abs(float(m[2]) - float(r[0])) < 1.5 and abs(float(m[3]) - float(r[1])) < 1.5]; assert len(hit) == 1, r
            part = part[:hit[0].end(1)] + f', note = "{note}"' + part[hit[0].end(1):]
    part, n = re.subn(r'(?m)^(\{ "arcade-(?:(?!note = ).)*?) \},$', r'\1, note = "Probably only decoration: no game is known here." },', part); assert n == 14, n
    part = part.replace('id = "arcade",', 'id = "arcade", more = true,', 1); assert 'more = true' in part
    return t[:a] + part + more + t[b:]
DRIVE = re.compile(r'"(Chacey\'s|Peewees|Taco Bomb|Marbles - (?!Key Lento)|Pollo Diablo - (?!Ocean Beach))')
def data(t):
    # the game doesn't count the store for the 39; the weed front was missing (checked with a player's save)
    t = swap(t, '{ "g--1712--1814", -1711.7, -1814.1, 5.8, "Illegal Goods Store" },', '{ "g--6336-3281", -6336.0, 3281.0, 6.0, "Backroom Weed Front" },')
    # Stick Ups are the 91 of the game's own list on the pause map: 72 convenience stores (with A&L Surf Mart and Sarena's), 14 liquor
    # stores, 5 fast food places. The 16 with a drive-through are not on it: a list of their own, with the same ids, so ticks stay.
    # Tropik Haze sells clothes, and the Burger Shot at 1599, 297 is a stall: neither is on the game's list.
    t = swap(t, '{ "r-1599-297", 1598.8, 296.8, 3.9, "Burger Shot - Ocean Beach" },\n', '')
    t = swap(t, '{ "r--1216-84", -1216.0, 84.2, 1.2, "Tropik Haze" },\n', '')
    at = '{ "r--1281--809", -1281.4, -808.7, 4.4, "Marbles - Salton" },\n'; t = swap(t, at, '{ "r--2005--5333", -2005.0, -5333.0, 6.0, "Marbles - Key Lento" },\n' + at)
    head, rest = t.split('    { id = "stickup", ', 1); mine, tail = rest.split('\n    } },\n', 1)
    drive = [l for l in mine.split('\n') if DRIVE.search(l)]; assert len(drive) == 16, len(drive)
    mine = '\n'.join(l for l in mine.split('\n') if l not in drive); assert mine.count('{ "r-') == 91, mine.count('{ "r-')
    t = head + '    { id = "stickup", ' + mine + '\n    } },\n    { id = "drivethru", name = "Drive-Throughs", one = "Drive-through", hint = "Fast food places with a drive-through. You can rob them, but they are not on the game\'s Stick Ups list.", more = true, spots = {\n' + '\n'.join(drive) + '\n    } },\n' + tail
    rows = ''.join(f'{{ "bottle-{n}", {x}, {y}, {z}, note = "Approximate: it can be up to {20 if n == 1 else 10} metres away." }},\n' for n, (x, y, z) in enumerate(BOTTLES, 1))
    at = '    { id = "bookswap", name = '; return swap(t, at, '    { id = "bottle", name = "Messages in a Bottle", one = "Message in a Bottle", hint = "Bottles washed up on the shore.", spots = {\n' + rows + '    } },\n' + at)
