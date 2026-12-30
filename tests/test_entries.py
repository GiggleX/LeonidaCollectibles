"""The entries as columns (leonidacollectibles_entries_1 to _6): are they made from the lists as they are now? usage: python -X utf8 -I tests/test_entries.py"""
import subprocess, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
r = subprocess.run([sys.executable, '-X', 'utf8', str(HERE.parent / 'tools/bake_entries.py'), '--check'], capture_output=True, text=True, encoding='utf-8')
assert r.returncode == 0, 'run tools/bake_entries.py again: ' + (r.stdout + r.stderr)[-300:]
print('ok   entries:', r.stdout.strip())
