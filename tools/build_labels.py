"""The labels under which the game keeps its own names -> scripts/lib/leonidacollectibles_labels.luau, and what the installer takes out of the player's own files -> installer/names.txt.
From tools/labels/: names_<kind>.tsv (labels of names and colours), own_number.tsv (names the game has for several of ours), descriptions.tsv (whose clue starts with the game's own
description), from_files.tsv and language_files.tsv. Only hashes, ids and places in files, none of the game's texts.
A line for each name: id, label, then "+" and the label of its colour, "-" when the text has the colour behind a dash, "=" when our own number has to go behind it, "&" and a second name.
A line for each description: ">" and the id, label, then "c" for "Challenge: ", "n" when we have no clue but a note, "m" for a mission."""
import csv, re
from pathlib import Path
root = Path(__file__).resolve().parent.parent; there = root / 'tools/labels'
read = lambda n: list(csv.DictReader(open(there / n, encoding='utf-8'), delimiter='\t')); hx = lambda s: re.fullmatch('[0-9a-f]{8}', s or '')
seen, own = {}, {r['entry'] for r in read('own_number.tsv')}
for f in sorted(there.glob('names_*.tsv')):
    for r in read(f.name):
        if 'name_a' in r: assert hx(r['name_a']) and hx(r['name_b']); code = r['name_a'] + '&' + r['name_b']
        elif not hx(r['name_label']): assert r['name_label'] == '-', r; continue
        else:
            code = r['name_label']; assert not (hx(r['colour_label']) and r.get('form') == 'dash')
            if hx(r['colour_label']): code += '+' + r['colour_label']
            if r.get('form') == 'dash': code += '-'
            if r['entry'] in own: code += '='; own.discard(r['entry'])
        assert ' ' not in r['entry'] and (r['entry'] not in seen or r['kind'] == 'drug'), (f, r)   # a gang's place that is a drug site too
        seen.setdefault(r['entry'], code)
assert not own, own
says = [l.split() for l in (there / 'official.txt').read_text(encoding='utf-8').splitlines()]; assert len(dict(says)) == len(says)
(root / 'scripts/lib/leonidacollectibles_official.luau').write_text('-- Entries with a description of the game: c - the first part of our clue is it, n - the note is it. All other clues and notes are hints. Made by tools/build_labels.py.\nreturn { text = "\\n' + ''.join(f'{i} {h}\\n' for i, h in says) + '" }\n', encoding='utf-8', newline='\n')
told = {r['entry']: r['label'] + dict(clue='', challenge='c', note='n', mission='m').get(r['place'], 'cn') for r in read('descriptions.tsv')}; assert all(re.fullmatch('[0-9a-f]{8}[cnm]*', x) for x in told.values())
t = '-- The game\'s labels for the names of entries: see leonidacollectibles_names. Made by tools/build_labels.py.\nreturn [==[\n' + ''.join(f'{i} {h}\n' for i, h in seen.items()) + ''.join(f'>{i} {h}\n' for i, h in told.items()) + ']==]\n'
assert len(t) < 220 * 1024, len(t); (root / 'scripts/lib/leonidacollectibles_labels.luau').write_text(t, encoding='utf-8', newline='\n')
# For the installer. T: a text table (language, table, file, its length, begin, parts, CRC-32, and the CRC-32 of the text that tells the language), N: a name in it (table, label, languages, id, which of two)
short = {}; L = ['# The places of a few names in the game\'s own text tables, made by tools/build_labels.py. Hashes and numbers only.']
files = read('language_files.tsv'); mark = {r['language']: r['mark_crc32'] for r in files if r['name'] == 'global'}; assert len(set(mark.values())) == 13
for r in files: L.append(' '.join(('T', r['language'], r['table'], r['file'], r['file_size'], r['begin'], r['parts'], r['crc32'], mark[r['language']])))
for r in read('from_files.tsv'):
    if r['what'].startswith('name'): L.append(' '.join(('N', r['table'], r['label'], r['languages'], r['entry'], r['what'][4:].strip() or '-'))); assert r['entry'] in seen or r['kind'] in ('drone', 'garage'), r
marks = {r['mark_label'] for r in files if r['name'] == 'global'}; assert marks == {'ca9079f9'}
(root / 'installer/names.txt').write_text('\n'.join(L) + '\n', encoding='utf-8', newline='\n'); print(len(seen), 'names,', len(told), 'descriptions,', len(L) - 1, 'lines for the installer', len(t))
