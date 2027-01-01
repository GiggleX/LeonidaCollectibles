"""The language files: every one can be used, nothing the mod asks for is missing in them, and each language has a row in leonidacollectibles_langs.
usage: python -X utf8 tests/test_texts.py"""
import re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent; sys.path.insert(0, str(ROOT / 'tools')); import texts
for p in texts.files(): assert not texts.problems(p), texts.problems(p)
rows = re.findall(r'(?m)^    \{ "([\w-]+)"', (texts.LIB / 'leonidacollectibles_langs.luau').read_text(encoding='utf-8')); assert sorted(rows) == texts.codes(), (rows, texts.codes())
import translations; assert not translations.check(), 'mistakes in translations/'
known = {s for v in translations.template().values() for s in v}
theirs = translations.sorter()[2]; new = [s for s in texts.in_code() if s not in known and not theirs(s) and translations.one_of(s) not in known]; assert not new, ('run tools/translations.py update', new)
both = [s for s in known if theirs(s)]; assert not both, ('names from the game are in translations/', both)
bad = [s for s in texts.in_code() if ' =' in s]; assert not bad, ('" =" can not be in a text', bad)
assert not (texts.LIB / 'leonidacollectibles_lang_test.luau').exists(), 'a file somebody tried is still there'
print(f'ok: {len(rows)} languages,', ', '.join(f'{c} {len(texts.language(c))}' for c in texts.codes()), f'of {len(known)} texts')
