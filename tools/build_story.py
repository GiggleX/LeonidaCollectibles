"""Writes scripts/lib/leonidacollectibles_story.luau: the story's missions in order, with the codes the game keeps them under.
usage: build_story.py <VISE folder> <Save Garage engine folder>
Order, chapters and titles: VISE's sdk/include/vise_story.hpp (MIT, from ViceHook's storylist.h). Codes: Save Garage (GPL-3.0)."""
import json, re, sys
from pathlib import Path
vise, engine = map(Path, sys.argv[1:3]); out = Path(__file__).resolve().parent.parent / 'scripts/lib/leonidacollectibles_story.luau'
rd = lambda p: p.read_text(encoding='utf-8')
norm = lambda s: re.sub(r'[^a-z0-9]', '', s.lower())
pair = r"0x([0-9a-f]{8}): (?:'((?:[^'\\]|\\.)*)'|\"([^\"]*)\")"
codes = {}
part = lambda t, name: re.search(rf'^{name} = \{{\n(.*?)^\}}', t, re.M | re.S)[1]
for t in (part(rd(engine / 'gamelabels.py'), 'OWNER_LABELS'), part(rd(engine / 'tasks.py'), 'STORY_TITLES')):
    for h, a, b in re.findall(pair, t): codes.setdefault(norm(a or b), []).append(h)
# Titles VISE lists that are side jobs, dates, deliveries or tutorials: they do not say where the story is.
SIDE = {norm(x) for x in (Path(__file__).parent / 'side_titles.txt').read_text(encoding='utf-8').splitlines() if x and x[0] != '#'}
rows, seen, none = [], set(), []
for title, chapter in re.findall(r'^\s*\{0x[0-9A-F]+u, "((?:[^"\\]|\\.)+)", "[^"]*", Category::\w+, (\d)', rd(vise / 'sdk/include/vise_story.hpp'), re.M):
    k = norm(title)
    if k in seen or k in SIDE: continue
    seen.add(k)
    if k in codes: rows.append('    { %s, %s, %s },' % (chapter, json.dumps(title, ensure_ascii=False), ', '.join('0x' + h for h in codes[k])))
    else: none.append(title)
# Left out by the lists above, found later: after which one, and the number their ticks are saved under. Titles and codes: Save Garage.
LATER = [("Coming Home", 1, "Donnie's Drop", '0x0094c57a, 0xeab842ac, 0x063d968f', 93), ("Girls' Trip", 2, 'Moses', '0x6b92d0ba', 94), ('Play Nurse', 2, 'Daily Driver', '0xbcb712d0', 95),
         ('Bricked Up', 3, 'South Leonida Real Estate', '0x02a29f45', 96), ('Another Life', 4, 'Lawyer Up', '0x41183694', 97)]
for after, chapter, title, code, number in LATER:
    at = next(i for i, r in enumerate(rows) if f'"{after}"' in r); rows.insert(at + 1, f'    {{ {chapter}, "{title}", {code}, id = {number} }},')
out.write_text('--!nonstrict\n-- The story\'s missions in order: chapter, name, codes (one of them done: the mission is done). Made by tools/build_story.py.\n-- id: a mission added later. Ticks are saved under the number, so the others keep theirs.\n-- Order: VISE (MIT). Codes: Save Garage by NotHGM (GPL-3.0).\nreturn {\n' + '\n'.join(rows) + '\n}\n', encoding='utf-8', newline='\n')
print(len(rows), 'missions, without a code:', none)
