"""Better English for clues and notes from Open GTA 6 Map (CC BY 4.0; we changed the wording). better_english.tsv: old text, new text, note; "(leave it out)": no clue.
build_cards.py asks better() for each clue. On its own it puts the new texts into the scripts and moves the translations to them. usage: better_english.py"""
import re
from pathlib import Path
here = Path(__file__).resolve().parent; lib = here.parent / 'scripts/lib'; OUT = '(leave it out)'
rows = [l.split('\t') for l in (here / 'better_english.tsv').read_text(encoding='utf-8').split('\n') if l and l[0] != '#'][1:]
new = {o: '' if n == OUT else n for o, n, *_ in rows}; assert len(new) == len(rows)
PART = ('Hostile Super400 Shotgun. ', 'Other Criminals. A safe ')   # only a part of a longer entry
OTHER = ('changed', )   # in the note: it says something else now, or less, so an old translation doesn't fit
HIDE = re.compile(r'(password[^."]* is )"[^"]+"', re.I)   # a password is hidden like the codes
def better(t):
    t = HIDE.sub(r'\1"****"', t)
    if t in new: return new[t]
    for o, n in new.items():
        if o.startswith(PART) and o in t and n not in t: return t.replace(o + '.', n).replace(o, n)
    return t
def main():
    esc = lambda s: s.replace('\\', '\\\\').replace('"', '\\"'); un = lambda s: re.sub(r'\\(.)', r'\1', s); done = moved = 0; whole = {}
    for f in (lib / 'leonidacollectibles_cards1.luau', lib / 'leonidacollectibles_cards2.luau'):
        x = f.read_text(encoding='utf-8'); a = x.index('text = "\\n') + 10; b = x.rindex('\\n"'); lines = []
        for l in x[a:b].split('\\n'):
            i, c = l.split(' ', 1); old = un(c[1:]); t = better(old)
            if t != old: done += 1; whole[old] = t
            if t or c[0] == '+': lines.append(f'{i} {c[0]}{esc(t)}')
        f.write_text((x[:a] + '\\n'.join(lines) + x[b:]).replace('CC BY 4.0, shortened in places.', 'CC BY 4.0, shortened and reworded in places.'), encoding='utf-8', newline='\n')
    changed = {r[0] for r in rows if len(r) > 2 and r[2].startswith(OTHER)}
    for f in [*lib.glob('leonidacollectibles_lang_*.luau'), *here.glob('lang_template*.luau')]:
        x = f.read_text(encoding='utf-8'); y = x.replace('CC BY 4.0, shortened in places.', 'CC BY 4.0, shortened and reworded in places.'); have = {l.split(' =', 1)[0] for l in y.split('\n') if ' =' in l}; out = []
        for l in y.split('\n'):
            k, eq, v = l.partition(' =')
            if eq and k in whole:
                n = whole[k]; moved += 1
                if not n or n in have: continue
                have.add(n); l = f'{n} =' + ('' if HIDE.sub(r'\1"****"', k) in changed else v)
            out.append(l)
        y = '\n'.join(out)
        if y != x: f.write_text(y, encoding='utf-8', newline='\n')
    print(done, 'clues with better English,', moved, 'lines in the language files')
if __name__ == '__main__': main()
