"""The language files: finds new English texts and checks what translators wrote.
usage: python -X utf8 tools/texts.py          checks them and changes nothing
Translations are edited in translations/, and tools/translations.py makes the language files from them.
A language has a file for the menu, leonidacollectibles_lang_<code>, and may have three more: _names (places and entries), _about (their
descriptions) and _clothes. Each may go on in _2, _3."""
import re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent)); from build_unique import labels as unique_parts
ROOT = Path(__file__).resolve().parent.parent; LIB = ROOT / 'scripts/lib'
START, END, LEFT = 'return [==[\n', ']==]', '# Not translated yet'
HEAD = '''# Leonida Collectibles, language file: English text = translation.
# Lines that start with # are ignored. A line with nothing after the = shows in English.
# Keep %s and %d as they are and in the same order. Do not change the first and the last line of this file.
'''
MOST = 220 * 1024   # bytes a file; a longer language goes on in leonidacollectibles_lang_<code>_2.luau
marks = lambda s: re.findall(r'%[\d.]*[a-zA-Z]', s.replace('%%', ''))

def split(line):   # as leonidacollectibles_words does it
    m = re.match(r'(.*?) =(?: (.*))?$', line); return (m[1].strip(), (m[2] or '').strip()) if m else None
def read(path):   # rows in their order: a comment, or (English, translation)
    t = path.read_text(encoding='utf-8'); assert t.startswith(START) and t.rstrip().endswith(END) and t.count(END) == 1, f'{path.name}: the first or the last line was changed'
    return [l if l.startswith('#') or not l.strip() else split(l.strip()) or l for l in t[len(START):t.rindex(END)].split('\n')]
def table(path): return {r[0]: r[1] for r in read(path) if isinstance(r, tuple) and r[1]}
def files(): return [p for p in sorted(LIB.glob('leonidacollectibles_lang_*.luau')) if p.stem.split('_')[2] != 'test']
GROUPS = ('names', 'about', 'clothes')
def group_of(path): return next((x for x in path.stem.split('_')[3:] if x in GROUPS), 'menu')
def language(code, group='menu'):   # all of it: English = translation
    out = {}
    for p in files():
        if p.stem.split('_')[2] == code and group_of(p) == group: out.update(table(p))
    return out
def codes(): return sorted({p.stem.split('_')[2] for p in files()})

def problems(path):
    out, seen = [], set()
    if path.stat().st_size > MOST: out.append(f'{path.name}: more than {MOST // 1024} KiB, move a part to a file with _2 at the end of its name')
    for n, r in enumerate(read(path), 2):
        if isinstance(r, str):
            if r.strip() and not r.startswith('#'): out.append(f'{path.name}, line {n}: no " = " in it')
        elif r[1] and marks(r[0]) != marks(r[1]): out.append(f'{path.name}, line {n}: %s or %d are not the same as in English')
        elif r[0] in seen: out.append(f'{path.name}, line {n}: this text is there twice')
        if isinstance(r, tuple): seen.add(r[0])
    return out

un = lambda s: re.sub(r'\\(.)', lambda m: {'n': '\n'}.get(m[1], m[1]), s)
# Put together while the mod runs: leonidacollectibles_speak finds the parts (made).
MADE = {"Can't be modified": 'wide', 'only on this car': 'wide', "No shop sells one for any car.": 'hover', "No shop sells one for this car.": 'hover', "Shops sell none for this car, but some normal Elegys have the same one.": 'hover', "No gun store sells a part for this slot.": 'hover', "No shop sells this for this car.": 'hover', "Don't replace": 'hover', "If you replace it": 'hover',
    'closes in %d': 'missed', 'closes in ~%d': 'missed', '%d missables.': 'missed', 'They show once you are in this chapter, or now with Later Missables in Settings.': 'missed',
    '%d closed and not marked: mark those you have.': 'missed', '%d more in later chapters.': 'missed', 'One chance each, but no closing point.': 'missed',
    'What closes in this chapter, the soonest first.': 'missed', 'The number is how many story missions you have left, at the least.': 'missed',
    'A store leaves the map once Lucia and Jason own everything it sells.': 'clothes', 'They sell caps, shirts, neck gaiters, bandanas and body armor too.': 'clothes',
    'Gas stations, gyms and stands: sunglasses, and often a shirt or two of their own.': 'clothes', 'The number is how many are done.': 'clothes', 'Closest store:': 'clothes',
    '? of %d, play as Lucia once': 'clothes', '? of %d, play as Jason once': 'clothes', '? of %d, tracked from chapter 2 on': 'clothes', '%d of %d': 'clothes', '%d owned': 'clothes', 'nothing here': 'clothes', 'what this store has could not be read': 'clothes',
    'Play as Lucia once: the game only shows the wardrobe of the one you play.': 'clothes', 'Play as Jason once: the game only shows the wardrobe of the one you play.': 'clothes', 'Missing:': 'clothes',
    "It is on a store's list, but the game does not offer it.": 'clothes', 'It does not count.': 'clothes', 'The game does not offer it.': 'clothes', "It may be a leftover that you can't get.": 'clothes',
    **{s: 'stores' for s in ('Tops', 'Jackets', 'Pants, Shorts and Skirts', 'Dresses and One-Pieces', 'Swimwear and Underwear', 'Shoes', 'Hats and Helmets', 'Masks and Bandanas', 'Glasses', 'Jewelry and Watches', 'Other', 'Not Sold in Stores')}}   # "Lucia: Tops": the groups of clothing
def missables():   # (is it a name?, text)
    t = re.sub(r'(?m)^\s*--.*$', '', (LIB / 'leonidacollectibles_missables.luau').read_text(encoding='utf-8')); out = []
    for l in t.split('\n'):
        s = [un(x) for x in re.findall(r'"((?:[^"\\]|\\.)*)"', re.sub(r'\b(?:link|before|during|opens|door|who|part|item|spot|id) = "(?:[^"\\]|\\.)*"', '', l))]
        if re.match(r'\s*\{ "', l): out += [(True, s[2])] + [(False, x) for x in s[3:]]
        elif re.match(r'\s*\["x-', l): out += [(False, x) for x in s[1:]]
        elif l.startswith('local WORN'): out += [(False, x) for x in s]
    return [(n, s.strip()) for n, s in out if re.search('[a-z]{2}', s) and not s.startswith(('http', 'x-', 'char'))]
def in_code():   # what the scripts ask for by name
    out = {}
    for p in [ROOT / 'scripts/leonidacollectibles.luau', *sorted(LIB.glob('leonidacollectibles_*.luau'))]:
        if '_lang_' in p.name: continue
        t = re.sub(r'(?m)^\s*--.*$', '', p.read_text(encoding='utf-8'))
        for m in re.finditer(r'(?<![\w])(?:L|F|say|words_of\(\w+\)|host\.L|host\.F|speak\.L|speak\.short)\(\s*(?:with, )?(?:if [^"\n]*? then )?"((?:[^"\\\n]|\\.)*)"(?: else "((?:[^"\\\n]|\\.)*)")?', t):
            for s in m.groups():
                if s and re.search('[A-Za-z]{2}', s.replace('%s', '').replace('%d', '')): out.setdefault(un(s).strip(), p.name)
        for m in re.finditer(r'(?<![\w])(?:L|F|say|words_of\(\w+\))\(if ', t):   # a choice of several: all of them
            n = k = m.end(); deep = 1
            while deep: deep += {'(': 1, ')': -1}.get(t[k], 0) if t[k] != '"' else 0; k = t.index('"', k + 1) + 1 if t[k] == '"' else k + 1
            for s in re.findall(r'\b(?:then|else) \(?"((?:[^"\\\n]|\\.)*)"', t[n:k]):
                if re.search('[A-Za-z]{2}', s.replace('%s', '').replace('%d', '')): out.setdefault(un(s).strip(), p.name)
    for m in re.finditer(r'= "((?:[^"\\\n]|\\.)+)",$', (LIB / 'leonidacollectibles_said.luau').read_text(encoding='utf-8'), re.M): out.setdefault(un(m[1]), 'leonidacollectibles_said.luau')   # "done" for "collected"
    for name in ('wide', 'options'):   # the keys at the bottom
        for m in re.finditer(r'(?m)^\s*hint\([\w.]+, "\w+", (.*)$', (LIB / f'leonidacollectibles_{name}.luau').read_text(encoding='utf-8')):
            for s in re.findall(r'(?:^|and |or )"((?:[^"\\\n]|\\.)+)"', m[1]): out.setdefault(un(s).strip(), f'leonidacollectibles_{name}.luau')
    for s in re.findall(r'\|(?:how|tip)=([^|\n"]+)', (LIB / 'leonidacollectibles_details.luau').read_text(encoding='utf-8')): out.setdefault(un(s).strip(), 'leonidacollectibles_details.luau')   # how a mission starts, and tips
    for f, what in ((ROOT / 'scripts/leonidacollectibles.luau', 'about_it'), (LIB / 'leonidacollectibles_counts.luau', 'why')):   # what a category is, and why a list counts as it does
        for m in re.finditer(r'\b' + what + r' = "((?:[^"\\\n]|\\.)+)"', f.read_text(encoding='utf-8')): out.setdefault(un(m[1]), f.name)
    t = (ROOT / 'scripts/leonidacollectibles.luau').read_text(encoding='utf-8'); t = t[t.index('local SETTINGS: '):]; t = t[:t.index('\n}\n')]   # the settings: names, hints and choices
    for m in re.finditer(r'\b(?:name|hint|about_it) = "((?:[^"\\\n]|\\.)+)"|\{ (?:"[^"\n]*"|true|false|\d+), "((?:[^"\\\n]|\\.)+)"(?:, "((?:[^"\\\n]|\\.)+)")?', t):
        for s in m.groups():
            if s and re.search('[a-z]{3}', s) and s not in ('Home', 'PlayStation', 'Xbox'): out.setdefault(un(s).strip(), 'leonidacollectibles.luau')
    two = lambda *found: [out.setdefault(un(s).strip(), name) for m in found for s in (m if isinstance(m, tuple) else (m,)) if re.search('[a-z]{3}', s)]
    name = 'leonidacollectibles.luau'; two(*re.findall(r'(?m)^\t\t?(?:for _, sub in ipairs\(\{ )?\{ "([^"\n]+)", "\w+", "([^"\n]+)", [\w.]+', (ROOT / 'scripts/leonidacollectibles.luau').read_text(encoding='utf-8')))   # the pages behind a line of the settings
    name = 'leonidacollectibles_merge.luau'; t = (LIB / name).read_text(encoding='utf-8')   # which places share an icon
    two(*re.findall(r'\b(?:name|hint) = "([^"\n]+)"', t), *re.findall(r'\{ \d+, "([^"\n]+)", "([^"\n]+)" \}', t), *re.findall(r'\{ "\w+", "([^"\n]+)", (?:true|false), \{[^}]*\}, "([^"\n]+)" \}', t))
    name = 'leonidacollectibles_options.luau'; t = (LIB / name).read_text(encoding='utf-8'); two(*re.findall(r'\{ "([^"\n@]+)", "', t[t.index('local GROUPS'):t.index('options.GROUPS')]))   # the groups of the settings, and their heads
    name = 'leonidacollectibles_colours.luau'; two(*re.findall(r'\{ "hex", "([^"\n]+)", "([^"\n]+)" \}', (LIB / name).read_text(encoding='utf-8')))   # a colour of one's own
    for s, name in MADE.items():
        piece = max(re.split(r'%d', s), key=len).strip(' ,.~'); assert piece in (LIB / f'leonidacollectibles_{name}.luau').read_text(encoding='utf-8') or 'Lucia' in s or 'Jason' in s, f'not in the scripts any more: {s}'
        out.setdefault(s, f'leonidacollectibles_{name}.luau')
    for name in ('finds', 'finds2', 'finds3', 'services'):   # the headings that entries lie under
        for s in re.findall(r'\bset = "([^"]+)"', (LIB / f'leonidacollectibles_{name}.luau').read_text(encoding='utf-8')): out.setdefault(un(s), f'leonidacollectibles_{name}.luau')
    for name, s in missables():
        if not name: out.setdefault(s, 'leonidacollectibles_missables.luau')
    for s in unique_parts(): out.setdefault(s, 'leonidacollectibles_unique.luau')
    for name, what in (('first', r'(?m)^    \w+ = "((?:[^"\\\n]|\\.)+)",$'), ('binds', r'\b(?:name|note|hint|flip) = "((?:[^"\\\n]|\\.)+)"'), ('lines', r'\b(?:name|hint|short|about_it) = "((?:[^"\\\n]|\\.)+)"'), ('linked', r'(?m)^        \["[^"]+"\] = "((?:[^"\\\n]|\\.)+\.)",$')):   # the pages, and what is said of single places
        for m in re.finditer(what, (LIB / f'leonidacollectibles_{name}.luau').read_text(encoding='utf-8')): out.setdefault(un(m[1]).strip(), f'leonidacollectibles_{name}.luau')
    name = 'leonidacollectibles_veil.luau'; two(*re.findall(r'"([A-Z][^"\n]+ [^"\n]+\.)"', (LIB / name).read_text(encoding='utf-8')))   # what is missing for an entry, and texts without a tool's name
    for name in ('folds', 'trophies'):   # what a group is, and what to do for a trophy
        two(*re.findall(r'"([A-Z0-9][^"\n]* [^"\n]+[^."\n]\.)"', re.sub(r'(?m)--.*$', '', (LIB / f'leonidacollectibles_{name}.luau').read_text(encoding='utf-8'))))
    two(*re.findall(r'\{ "[i!]", "[^"\n]+", "([^"\n]+)" \}', (ROOT / 'scripts/leonidacollectibles.luau').read_text(encoding='utf-8')), *re.findall(r'parts\.story_line = .*hint = "([^"\n]+)"', (ROOT / 'scripts/leonidacollectibles.luau').read_text(encoding='utf-8')),
        *re.findall(r'\{ "[i!]", "[^"\n]+", "([^"\n]+)" \}', (LIB / 'leonidacollectibles_missed.luau').read_text(encoding='utf-8')))   # the notes about how entries are marked
    name = 'leonidacollectibles_jobs.luau'; t = (LIB / name).read_text(encoding='utf-8'); two(*re.findall(r'"([A-Z][a-z ]+|%d [a-z ]+)"', t[t.index('local KINDS = {'):t.index('local SLOTS')]))
    name = 'leonidacollectibles.luau'; two(*[s for l in re.findall(r's\.left = (.*)', (ROOT / 'scripts' / name).read_text(encoding='utf-8')) for s in re.findall(r'"([A-Z][^"%]+\.)"', l)])
    return out

def located(): return [r[6] for r in (l.split('\t') for l in (ROOT / 'tools/located.tsv').read_text(encoding='utf-8').splitlines() if l and l[0] != '#') if r[0] != 'id']   # locations and hints found later
def notes_of(text): return [x for m in re.finditer(r'note = "((?:[^"\\]|\\.)*)"|\] = "((?:[^"\\]|\\.)*)",$', text, re.M) for x in m.groups() if x]   # of the entries added in 1.5
def of_group(group):   # the English texts of a group, in their order
    lua = lambda name: (LIB / f'leonidacollectibles_{name}.luau').read_text(encoding='utf-8'); out = []
    if group == 'clothes': out = [n for m in re.finditer(r'(?m)^    "((?:[^"\\]|\\.)*)",$', lua('stores_names')) for n in un(m[1]).split('\n')]
    if group == 'about':
        for f in ('cards3', 'cards1', 'cards2'): out += [l.split(' ', 1)[1][1:] for m in re.finditer(r'"((?:[^"\\]|\\.)*)"', lua(f)) for l in un(m[1]).split('\n') if ' ' in l]
        out += located()
        for f in ('finds', 'finds2', 'finds3', 'hints', 'data', 'lists', 'services', 'activities', 'more', 'extra', 'animals'): out += [un(x) for x in notes_of(lua(f))]
    if group == 'names':
        for f in ('data', 'extra', 'activities', 'more', 'animals', 'lists', 'finds', 'finds2', 'finds3', 'services', 'added'): out += [un(m[1]) for m in re.finditer(r'\{ ?"[^"]+", ?(?:-?[\d.]+, ?){0,3}"((?:[^"\\]|\\.)*)"', lua(f))]
        out += [s for name, s in missables() if name]
        menu = {r[0] for p in files() if group_of(p) == 'menu' for r in read(p) if isinstance(r, tuple)}; out = [s for s in out if s not in menu]
    if group == 'names':   # "Landmark 1" to "Landmark 31": the word alone is enough
        word = lambda s: re.sub(r' \d+$', '', s.strip()); n = [word(s) for s in out if word(s) != s.strip()]; out = [word(s) if n.count(word(s)) > 2 else s for s in out]
    return [s for s in dict.fromkeys(s.strip() for s in out) if re.search('[A-Za-z]', s)]
if __name__ == '__main__':
    bad = [b for p in files() for b in problems(p)]
    bad += [f'{p}: " =" can not be in a text: {s}' for s, p in in_code().items() if ' =' in s or '\n' in s]
    bad += [f'{g}: can not be a text of a language file: {s}' for g in GROUPS for s in of_group(g) if re.search(r' =( |$)', s) or s.startswith('#') or END in s]
    if bad: sys.exit('\n'.join(bad))
    for c in codes(): print(c, len(language(c)), 'texts', *(f'{g} {len(language(c, g))}' for g in GROUPS if language(c, g)))
