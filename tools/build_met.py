"""The families of the random events and secrets the game counts -> scripts/lib/leonidacollectibles_met.luau.
usage: build_met.py <events-tracking.tsv> <eggs-tracking.tsv>     (columns id and families or code; only rows that may be marked.
A match that is only "probable" gets a ? behind the id: the entry's page says that its mark is not certain)"""
import csv, re, sys
from pathlib import Path
LIB = Path(__file__).resolve().parent.parent / 'scripts/lib'; FILE = LIB / 'leonidacollectibles_met.luau'
def rows(f):
    with open(f, encoding='utf-8') as h: return list(csv.DictReader(h, delimiter='\t', quoting=csv.QUOTE_NONE))
text = ''.join((LIB / f'leonidacollectibles_finds{n}.luau').read_text(encoding='utf-8') for n in ('', 2, 3)); ids = set(re.findall(r'\{ "((?:ev|egg)-[^"]+)"', text))
out, used = {'event': [], 'egg': []}, {}
for r in rows(sys.argv[1]):
    if r['mark_automatically'] == 'yes': out['event'].append(('ev-' + r['id'].removeprefix('event-'), r['families'], r['event_to_family_match'] == 'probable'))
for r in rows(sys.argv[2]):
    if r['kind'] == 'engagement table': out['egg'].append((r['id'], r['code'], False))
lines = []
for cid, all_ in out.items():
    for sid, families, weak in all_:
        found = families.split(); assert found and all(re.fullmatch(r'0x[0-9a-f]{8}', f) for f in found), sid
        own = [sid] if sid in ids else []; n = 2
        while f'{sid}-{n}' in ids and cid == 'egg': own.append(f'{sid}-{n}'); n += 1
        if not own: print('not in the lists:', sid); continue
        for f in found: assert used.setdefault(f, sid) == sid, f'{f}: {sid} and {used[f]}'
        lines += [f'{i} ' + '? ' * weak + ' '.join(f[2:] for f in found) for i in own]
part = FILE.read_text(encoding='utf-8'); a, b = part.index('local FAMILIES = [[\n') + 20, part.index('\n]]')
FILE.write_text(part[:a] + '\n'.join(lines) + part[b:], encoding='utf-8', newline='\n'); print({k: len(v) for k, v in out.items()}, len(lines), 'entries')
