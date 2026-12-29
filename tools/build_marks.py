"""Which of the game's own statistics say that a robbery, gang operation, race challenge, range or drone trial is done.
Ids: Leonida-Map-Tracker's game_items.txt (GPL-3.0, from Save Garage), its rules. Gang operations: Save Garage's own names of them (GPL-3.0).
usage: python -X utf8 -I tools/build_marks.py <Leonida-Map-Tracker source> <Save Garage engine/gangs.py>"""
import json, re, sys
from pathlib import Path
P = Path(__file__).resolve().parent.parent; L = Path(sys.argv[1]); sys.path.insert(0, str(L / 'scripts'))
from game_item_rules import RACE_CHALLENGES, SHOOTING_RANGES, joaat
data = {}
for f in ('data', 'activities'):
    for m in re.finditer(r'\{ id = "(\w+)", name = [^\n]*spots = \{\n(.*?)\n *\} \}', (P / f'scripts/lib/leonidacollectibles_{f}.luau').read_text(encoding='utf-8'), re.S):
        data[m[1]] = [(s[1], float(s[2]), float(s[3]), s[4]) for s in re.finditer(r'\{ "([^"]+)", (-?[\d.]+), (-?[\d.]+), -?[\d.]+(?:, "([^"]+)")?', m[2])]
STORY = joaat('story000'); out = {}
norm = lambda s: re.sub(r'[^a-z0-9]', '', s.lower())
for c in ('stickup', 'drivethru', 'smash', 'bank', 'payday'):
    for i, *_ in data[c]:
        if re.fullmatch(r'r-[0-9a-f]{8}', i): out[i] = [('robbed', int(i[2:], 16), STORY, 1)]
for l in (P / 'tools/fast_food.tsv').read_text(encoding='utf-8').splitlines():   # a place done in the story has no flags: its statistic is enough
    if l[0] != '#': i, h, *story = l.split('\t'); out[i] = [(joaat('robbed') if story else 'robbed', int(h, 16), STORY, 1)]
G = Path(sys.argv[2]).read_text(encoding='utf-8')   # Save Garage: the map name of each operation's owner
names = re.search(r'^MAP_NAMES = \{\n(.*?)^\}', G, re.M | re.S)[1]; extra = 'frontcriminalbarbershopdrugs'
gangs = [(int(o, 16) if o.startswith('0x') else joaat(o.strip("'")), n or m) for o, n, m in re.findall(r"('\w+'|0x[0-9a-f]+): \(\d+, (?:'([^']*)'|\"([^\"]*)\")\)", names)] + [(joaat(extra), 'Backroom Weed Front')]
gangs = list(dict.fromkeys(gangs))   # newer versions of Save Garage have the weed front themselves
# the same place under another name in CompletionistVI
SAME = {'Cigar Import Front': 'Cigar Import'}
ours = {norm(n): i for i, x, y, n in data['gang'] if n}
for h, n in gangs:
    i = ours.get(norm(SAME.get(n, n)))
    if i: out.setdefault(i, []).append(('ganglocationcleared', 0, h, 1))
print('gang:', len(gangs), 'no match:', [n for h, n in gangs if norm(SAME.get(n, n)) not in ours], '| ours left:', [n for i, x, y, n in data['gang'] if i not in out])
GOLD = 4
for i, x, y, n in data['trial']: out[i] = [('highestmedal', joaat(RACE_CHALLENGES[n]), STORY, GOLD)]
R = {norm(k.replace('Griffin ', '').replace('Rodgers Ranch ', '')): v for k, v in SHOOTING_RANGES.items()}
for i, x, y, n in data['range']:
    v = R.get(norm(n))
    if v: out[i] = [('highestmedal', joaat(t), joaat(v[0]), GOLD) for t in v[1]]
    else: print('range without courses:', n)
V = {h for a in (l.split() for l in (L / 'assets/data/game_items.txt').read_text(encoding='utf-8').splitlines()) if len(a) == 5 and a[1] == 'd' for h in [int(a[3], 16)]}
for i, x, y, n in data['drone']:
    v = next((joaat(t) for t in (norm(n), norm(n) + 'sawmill', 'moreausawmill' if n == 'Moreau' else '') if t and joaat(t) in V), None)
    if v is None: print('drone without venue:', n); continue
    out[i] = [('completionstate', r, v, 1) for r in (0x1F0298AB, 0x89ECEE7E, 0x739EC1E2)]
t = ['-- Made by tools/build_marks.py. For each place: the game\'s own statistics that must all say it is done: { base, qualifier, owner, at least }.',
     '-- Ids: Leonida-Map-Tracker and Save Garage, GPL-3.0.', 'return { {']
t += [f'["{i}"] = {{ ' + ', '.join('{ %s, 0x%x, 0x%x, %d }' % (f'"{m[0]}"' if isinstance(m[0], str) else hex(m[0]), *m[1:]) for m in ms) + ' },' for i, ms in sorted(out.items())] + ['} :: { [string]: { { any } } } }']
(P / 'scripts/lib/leonidacollectibles_marks.luau').write_text('\n'.join(t) + '\n', encoding='utf-8', newline='\n')
print({c: (sum(1 for s in data[c] if s[0] in out), len(data[c])) for c in ('stickup', 'drivethru', 'smash', 'bank', 'payday', 'gang', 'trial', 'range', 'drone')})
