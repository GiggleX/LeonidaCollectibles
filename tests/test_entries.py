"""The entries as columns (leonidacollectibles_entries_1 to _8): are they made from the lists as they are now? usage: python -X utf8 -I tests/test_entries.py"""
import subprocess, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
r = subprocess.run([sys.executable, '-X', 'utf8', str(HERE.parent / 'tools/bake_entries.py'), '--check'], capture_output=True, text=True, encoding='utf-8')
assert r.returncode == 0, 'run tools/bake_entries.py again: ' + (r.stdout + r.stderr)[-300:]
print('ok   entries:', r.stdout.strip())
# Lists that repeat entries of WAiNK Locations: the same ids, so a mark counts in both, and the total for everything has each once
import re
text = (HERE.parent / 'scripts/lib/leonidacollectibles_extra.luau').read_text(encoding='utf-8'); of = lambda name: re.findall(r'\{ "(k[0-9a-f]{8})"', re.search(r'\{ id = "' + name + r'".*?\n\} \}', text, re.S)[0])
for name, n in ('tag', 15), ('billboard', 4): assert len(of(name)) == n and set(of(name)) < set(of('waink')), name
assert len(of('waink')) == len(set(of('waink'))) >= 100
print('ok   No Flusher tags and Peewees billboards are WAiNK locations too')
