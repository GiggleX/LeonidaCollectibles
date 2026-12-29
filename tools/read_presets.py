"""Writes tools/standout_named.tsv: codes of standouts that a named recipe settles.
usage: read_presets.py <table of the game's vehicle configurations> <Save Garage engine folder> <lists folder of the mod>
The game's vehicle files (packs.rpf) hold a preset next to the code of each standout; Save Garage (GPL-3.0) has recipes by name with the same preset.
The table has a column code and a column source that ends with "preset <hex>". Tried on the standouts whose name the mod already has: it prints how many agree."""
import csv, re, sys
from pathlib import Path
table, engine, lib = map(Path, sys.argv[1:4]); name = {}
for f in ('garagevariants.py', 'standoutdata.py'):
    for m in re.finditer(r"\(0x([0-9a-f]{8}), 0x([0-9a-f]{8})\): \{\s*'name': (?:'((?:[^'\\]|\\.)*)'|\"([^\"]*)\")", (engine / f).read_text(encoding='utf-8')): name.setdefault(m[2], set()).add((m[3] or m[4]).replace("\\'", "'"))
mine = {int(k, 16): m[1] for m in re.finditer(r'^\{ "k-[^"]+",.*?"((?:[^"\\]|\\.)*)"[^\n]*keys = \{([^}]*)\}', (lib / 'leonidacollectibles_lists.luau').read_text(encoding='utf-8').split('id = "standout"')[1].split('\n{ id = ')[0], re.M) for k in re.findall('0x[0-9a-f]+', m[2])}
open_ = {int(c, 16) for g in re.findall(r'^\{ codes = \{([^}]*)\}', (lib / 'leonidacollectibles_added.luau').read_text(encoding='utf-8'), re.M) for c in re.findall('0x[0-9a-f]+', g)}
old = Path(__file__).resolve().parent / 'standout_named.tsv'
if old.exists(): open_ |= {int(l.split('\t')[0], 16) for l in old.read_text(encoding='utf-8').splitlines() if l[0] != '#'}
yes, no, out = 0, [], []
for r in csv.DictReader(table.open(encoding='utf-8'), delimiter='\t'):
    p = re.search(r'preset ([0-9a-f]{8})', r['source']); n = name.get(p[1]) if p else None; c = int(r['code'], 16)
    if not n or len(n) != 1: continue
    n = next(iter(n))
    if c in mine: yes += mine[c] == n; no += [(mine[c], n)] if mine[c] != n else []
    elif c in open_: out.append(f'0x{c:08x}\t{n}\t{p[1]}')
print('known ones: agree', yes, 'differ', no); assert yes > 100 and len(no) <= 2
old.write_text('# Made by read_presets.py: code (packs.rpf), name (Save Garage, GPL-3.0), and the preset both have.\n' + '\n'.join(sorted(out)) + '\n', encoding='utf-8', newline='\n'); print(len(out), 'settled')
