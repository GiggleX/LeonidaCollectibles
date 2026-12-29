"""Makes scripts/lib/leonidacollectibles_groups.luau: the headings of long lists (tools/groups.tsv: list, id, name, group).
Where the groups come from: the game's own ids and categories; only the animals were sorted by hand. usage: python -X utf8 tools/build_groups.py"""
import re
from pathlib import Path
HERE = Path(__file__).resolve().parent; LIB = HERE.parent / 'scripts/lib'
WEAPONS = 'Pistols|Revolvers|SMGs|Shotguns|Assault Rifles|Tactical Rifles|Sniper Rifles|Machine Guns|Launchers|Melee|Explosives|Other'.split('|')
kinds = re.findall(r'"([^"]+)"', re.search(r'kinds\.names = \{(.*?)\}', (LIB / 'leonidacollectibles_kinds.luau').read_text(encoding='utf-8'))[1])
ORDER = dict(standout=kinds, weapon=WEAPONS, variant=WEAPONS, animal=['Birds', 'Wild Mammals', 'Reptiles & Amphibians', 'Sea Life', 'Dogs', 'Cats', 'Farm Animals'])
of = {k: [] for k in ORDER}
for row in (HERE / 'groups.tsv').read_text(encoding='utf-8').splitlines():
    if row and row[0] != '#':
        cat, sid, name, group = row.split('\t')[:4]
        of[cat].append(f'{sid}:{ORDER[cat].index(group) + 1}')
        assert re.fullmatch(r'\S+', sid), sid
out = ['-- The groups of long lists, in their order, and the group of each entry. Made by tools/build_groups.py.', 'return {']
for cat in ORDER:
    out.append(f'    {cat} = {{ names = {{ ' + ', '.join(f'"{n}"' for n in ORDER[cat]) + ' },\n        of = "' + ' '.join(sorted(of[cat])) + '" },')
(LIB / 'leonidacollectibles_groups.luau').write_text('\n'.join(out) + '\n}\n', encoding='utf-8', newline='\n')
print({k: len(v) for k, v in of.items()})
