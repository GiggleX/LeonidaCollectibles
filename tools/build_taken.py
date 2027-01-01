"""Codes of things found before the mod was there: adds tools/found_codes.tsv to leonidacollectibles_codes.luau.
usage: build_taken.py [folder with the tables read from the game's files: makes found_codes.tsv new]"""
import csv, sys
from pathlib import Path
here = Path(__file__).resolve().parent; tsv = here / 'found_codes.tsv'
if len(sys.argv) > 1:
    src = Path(sys.argv[1]); rows = []
    for l in (src / 'flamingo_codes_game.tsv').read_text(encoding='utf-8').splitlines():
        if not l.startswith('#'): _, code, spot, _ = l.split('\t'); rows.append(('flamingo', spot, int(code, 16)))
    met = [r for r in csv.DictReader(open(src / 'meteorite_guids.tsv', encoding='utf-8'), delimiter='\t')]
    codes = [r['code'] for r in met]
    for r in met:  # only with a point of its own in the game's files: no code that is at two places, and none that was left over. The 15 of 31 December 2026 (own extraction, METEORITES.md) are not in that table: add them again
        if r['x'] and float(r['metres']) < 1 and codes.count(r['code']) == 1: rows.append(('meteorite', r['spot'], int(r['code'], 16)))
    tsv.write_text('# list, spot, the game\'s code. From the game\'s own files (scenario regions and levels). Names of the codes: Save Garage by NotHGM, GPL-3.0.\n'
                   + ''.join(f'{a}\t{b}\t0x{c:08x}\n' for a, b, c in rows), encoding='utf-8', newline='\n')
OFF = {'book'}   # which code is which title isn't proven yet: take it out of here once it is
rows = [l.split('\t') for l in tsv.read_text(encoding='utf-8').splitlines() if not l.startswith('#')]
TWICE = 1   # 0xd6e3c981: the game has two meteorites with this code
assert len({r[1] for r in rows}) == len(rows) and len({r[2] for r in rows if r[0] != 'book'}) + TWICE == sum(r[0] != 'book' for r in rows)   # a title lies at several places
p = here.parent / 'scripts/lib/leonidacollectibles_codes.luau'; t = p.read_text(encoding='utf-8'); mark = '-- from tools/found_codes.tsv'
end = '} :: { [string]: number } }\n'; assert t.endswith(end)
t = t[:-len(end)].split(mark)[0]
p.write_text(t + mark + '\n' + ''.join(f'["{b}"] = {c},\n' for a, b, c in rows if a not in OFF) + end, encoding='utf-8', newline='\n')
print(len(rows), 'codes', {l: sum(r[0] == l for r in rows) for l in ('flamingo', 'meteorite', 'bookswap', 'book')})
