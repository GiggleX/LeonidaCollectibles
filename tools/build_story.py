"""Writes scripts/lib/completionist_story.luau: the story's missions in order, with the codes the game keeps them under.
usage: build_story.py <VISE folder> <Save Garage engine folder>
Order, chapters and titles: VISE's sdk/include/vise_story.hpp (MIT, from ViceHook's storylist.h). Codes: Save Garage (GPL-3.0)."""
import json, re, sys
from pathlib import Path
vise, engine = map(Path, sys.argv[1:3]); out = Path(__file__).resolve().parent.parent / 'scripts/lib/completionist_story.luau'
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
out.write_text('--!nonstrict\n-- The story\'s missions in order: chapter, name, codes (one of them done: the mission is done). Made by tools/build_story.py.\n-- Order: VISE (MIT). Codes: Save Garage by NotHGM (GPL-3.0).\nreturn {\n' + '\n'.join(rows) + '\n}\n', encoding='utf-8', newline='\n')
print(len(rows), 'missions, without a code:', none)
