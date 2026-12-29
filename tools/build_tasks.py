"""Writes scripts/lib/leonidacollectibles_tasks.luau: the optional tasks that have a name, with the game's code and the earliest chapter they were seen done in.
usage: build_tasks.py <Save Garage engine folder>. From its sidemissionsdata.py and tasks.py (GPL-3.0 with additional terms)."""
import collections, json, re, sys
from pathlib import Path
engine = Path(sys.argv[1]); out = Path(__file__).resolve().parent.parent / 'scripts/lib/leonidacollectibles_tasks.luau'
ns = {}; exec((engine / 'sidemissionsdata.py').read_text(encoding='utf-8'), ns); T = ns['TASKS']
t = (engine / 'tasks.py').read_text(encoding='utf-8'); weak = {int(x, 16) for x in re.findall('0x[0-9a-f]+', re.search(r'WEAK_IDS = .*', t)[0])}
side = {}; exec('SIDE = {' + re.search(r'^SIDE_MISSIONS = \{\n(.*?)^\}', t, re.M | re.S)[1] + '}', side)
rows = {i: (v['chapter'], v['title']) for i, v in T.items() if v['title']}
for i, (title, _, _) in side['SIDE'].items():
    if i not in weak and i not in T: rows.setdefault(i, (9, title))   # expected, but not seen in a save yet: chapter not known
story = set(re.findall(r'\{ \d, "((?:[^"\\]|\\.)*)"', (out.parent / 'leonidacollectibles_story.luau').read_text(encoding='utf-8')))
rows = {i: r for i, r in rows.items() if r[1] not in story}
n, seen = collections.Counter(r[1] for r in rows.values()), collections.Counter(); lines = []
for i, (ch, title) in sorted(rows.items(), key=lambda r: (r[1][0], r[1][1].lower().lstrip('¡'), r[0])):
    seen[title] += 1; lines.append(f'    {{ {ch}, {json.dumps(title + (f" ({seen[title]})" if n[title] > 1 else ""), ensure_ascii=False)}, 0x{i:08x} }},')
out.write_text('--!nonstrict\n-- Optional tasks with a name: earliest chapter (9: not known), name, code. Made by tools/build_tasks.py.\n-- Codes and names: Save Garage by NotHGM (GPL-3.0).\nreturn {\n' + '\n'.join(lines) + '\n}\n', encoding='utf-8', newline='\n')
print(len(rows), 'named tasks', collections.Counter(r[0] for r in rows.values()))
