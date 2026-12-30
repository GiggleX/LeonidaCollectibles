"""What may not go into a release yet: the languages in not_released.txt. Used by build_package.py and build_source.py; "all" after their name keeps them (test builds only)."""
import re, sys
from pathlib import Path
ALL = 'all' in sys.argv[1:]
KEEP_OUT = set() if ALL else {l.strip() for l in (Path(__file__).with_name('not_released.txt')).read_text(encoding='utf-8').splitlines() if l.strip() and not l.startswith('#')}
def out(name):   # a file of such a language?
    m = re.match(r'leonidacollectibles_lang_([^_.]+)', name); return bool(m and m[1] in KEEP_OUT)
def langs(text):   # leonidacollectibles_langs.luau without their rows
    for code in KEEP_OUT:
        text, n = re.subn(rf'(?m)^    \{{ "{re.escape(code)}", .*\n', '', text); assert n == 1, f'{code}: no row in leonidacollectibles_langs.luau'
    return text
if KEEP_OUT: print('left out, not to be released yet:', ', '.join(sorted(KEEP_OUT)))
