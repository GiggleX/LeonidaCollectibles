"""The translations: one folder a language in translations/, plain text files with "English text = translation".
Only our own words are in there: names from the game are left out (tools/game_texts.py). Translations of names that the mod had before
are kept in tools/names, and are part of the mod until it reads them from the game.
Contributors only ever send text. This tool reads it as data and writes the Luau files of the mod itself, so nothing in a translation can run in the game.

usage: python -X utf8 tools/translations.py <command>
  start          once: makes translations/ from the language files in scripts/lib and the template in tools/. Overwrites translations/<language>/*.txt
  update         after texts of the mod changed: adds new texts to every language, marks translations of changed texts as outdated, takes out what is gone
  check [folder] changes nothing: lists mistakes, and stops with an error if there is one
  build          checks, then writes scripts/lib/leonidacollectibles_lang_<code>*.luau
  test <code> [folder]        the same for one language, as a test file for the game (default: dist/translation-test)
  take <code> <files ...>     puts lines somebody sent, in files of any name, into the right files of a language; shows what it did not take
  new <code>     an empty language"""
import collections, difflib, os, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent; sys.path.insert(0, str(ROOT / 'tools'))
LIB, DIR, KEPT, NUMBERED = ROOT / 'scripts/lib', ROOT / 'translations', ROOT / 'tools/names', ROOT / 'tools/numbered.txt'
OFTEN, RARELY = 'Changes with most updates.', 'Rarely changes.'
# file, the group of the mod's language files it goes into, how often it changes, what is in it. A text that fits several goes to the first.
FILES = [
    ('messages', 'menu', OFTEN, 'Messages on the screen while you play.'),
    ('settings', 'menu', OFTEN, 'The settings with their explanations, and the shortcuts.'),
    ('missables', 'menu', OFTEN, 'The Missables category: what can be missed, until when and why.'),
    ('menu', 'menu', OFTEN, 'Buttons, headings, counters and other short texts of the menu and the map.'),
    ('lists', 'menu', OFTEN, 'Names and explanations of the categories and subcategories, and the trophies.'),
    ('notes', 'menu', RARELY, 'Short notes on single entries, such as opening hours.'),
    ('missions', 'menu', RARELY, 'Story missions and optional tasks: where, when and how they start, and tips. Contains spoilers.'),
    ('places', 'menu', RARELY, 'Names that the mod gives to locations, finds, hairstyles and tattoos.'),
    ('clues-cards', 'about', RARELY, 'Clues: where the trading cards are.'),
    ('clues-vehicles', 'about', RARELY, 'Descriptions of the special vehicles and weapons, and where they are.'),
    ('clues-collectibles', 'about', RARELY, 'Clues: art, meteorites, flamingos, doubloons, jumps and similar.'),
    ('clues-other', 'about', RARELY, 'Clues: crates, safes, stores, books, garages and everything else.'),
    ('clues-finds', 'about', RARELY, 'Clues: random events, secrets, cheats, yellow loot boxes and hidden packages.'),
    ('unsure', 'menu', RARELY, 'Texts that may not be used any more. Leave these for last.'),
]
NAMES, GROUP = [f[0] for f in FILES], {f[0]: f[1] for f in FILES}
CREDIT = {'about': 'The English texts: Open GTA 6 Map by fbritoferreira, CC BY 4.0. A translation keeps this credit.'}
MOST = 220 * 1024   # bytes a Luau file; more goes on in _2, _3
CODE = re.compile(r'[a-z]{2,3}(-[a-z0-9]{2,4})?')
CHANGED, BEFORE, OLD = '# The English text changed. Please translate it again.', '# Before: ', '# Old translation: '
NOT_TEXT = re.compile('[\x00-\x08\x0b-\x1f\x7f\x85\u2028\u2029\u202a-\u202e\u2066-\u2069\ufffd]')
NO_LETTERS = re.compile('[\u0590-\u08ff\u0900-\u0e7f\ufb1d-\ufdff\ufe70-\ufefc]')   # right to left, Indian scripts, Thai
LINK = re.compile(r'(?i)https?:|www\.|\b[\w-]+\.(?:com|net|org|gg|ru|io|me|ly)\b')

marks = lambda s: re.findall(r'%[\d.]*[a-zA-Z]', s.replace('%%', ''))
def split(line):   # as leonidacollectibles_words does it
    m = re.match(r'(.*?) =(?: (.*))?$', line); return (m[1].strip(), (m[2] or '').strip()) if m else None

Line = collections.namedtuple('Line', 'n english to notes')
def read(path):   # the lines, and what can't be read
    out, bad, notes = [], [], []
    try: text = path.read_bytes().decode('utf-8-sig')
    except UnicodeDecodeError: return [], [(1, 'the file is not saved as UTF-8')]
    for n, l in enumerate(text.replace('\r\n', '\n').split('\n'), 1):
        l = l.strip(' \t')
        if l.startswith('#'): notes.append(l)
        elif not l: notes = []
        elif split(l) is None: bad.append((n, 'there is no " = " in this line')); notes = []
        else: out.append(Line(n, *split(l), notes)); notes = []
    return out, bad

def wrong(english, to):   # why this can't be used
    if not to: return None
    if NOT_TEXT.search(to): return 'there is an invisible control character in it'
    if ']==]' in to or '[==[' in to: return '"]==]" and "[==[" are not allowed'
    if marks(english) != marks(to): return f'needs {" ".join(marks(english)) or "no %"} as in the English text, in the same order'
    if (marks(english) or '%%' in english) and '%' in re.sub(r'%[\d.]*[a-zA-Z]', '', to.replace('%%', '')): return 'a percent sign has to be written %% in this text'
def odd(english, to):   # for somebody to look at
    if LINK.search(to) and not LINK.search(english): return 'a link that is not in the English text'
    if NO_LETTERS.search(to): return "letters the mod's menu can't show yet"
    if len(to) > 2 * len(english) + 15: return f'much longer than the English text ({len(to)} instead of {len(english)} characters)'

def head(name, lang):
    _, group, often, about = FILES[NAMES.index(name)]
    return [f'# Leonida Collectibles, {lang}: {name}.txt', f'# {about} {often}', '#', '# Write the translation behind the "=". Leave the English side as it is. A line with nothing behind the "=" shows in English.',
            '# Keep %s, %d and %% as they are and in the same order. Lines that start with # are ignored.'] + ([f'# {CREDIT[group]}'] if group in CREDIT else [])
def write(path, name, lang, rows):   # rows: (English, translation, notes)
    out = head(name, lang) + ['']
    for english, to, notes in rows:
        if notes and out[-1] != '': out.append('')
        out += notes + [f'{english} = {to}'.rstrip()] + ([''] if notes else [])
    path.parent.mkdir(parents=True, exist_ok=True); path.write_text('\n'.join(out).rstrip('\n') + '\n', encoding='utf-8', newline='\n')

def codes(folder=DIR): return sorted(p.name for p in folder.iterdir() if p.is_dir() and p.name != 'en') if folder.exists() else []
def template(folder=DIR): return {n: [l.english for l in read(folder / f'en/{n}.txt')[0]] for n in NAMES if (folder / f'en/{n}.txt').exists()}
def own_names(): return {m[1]: m[2] for m in re.finditer(r'(?m)^    \{ "([\w-]+)", "([^"]+)"', (LIB / 'leonidacollectibles_langs.luau').read_text(encoding='utf-8'))}
def called(code): return f'{own_names().get(code, "new language")} ({code})'

# Where a text belongs: from where it stands in the mod.
def sorter():
    import texts as T
    lua = lambda n: re.sub(r'(?m)^\s*--.*$', '', (LIB / f'leonidacollectibles_{n}.luau').read_text(encoding='utf-8'))
    main = re.sub(r'(?m)^\s*--.*$', '', (ROOT / 'scripts/leonidacollectibles.luau').read_text(encoding='utf-8'))
    strings = lambda t: [s.strip() for m in re.finditer(r'"((?:[^"\\\n]|\\.)*)"', t) for s in T.un(m[1]).split('\n')]
    at = {}
    def put(name, some):
        for s in some: at.setdefault(s, name)
    small = {p.stem.removeprefix('leonidacollectibles_'): lua(p.stem.removeprefix('leonidacollectibles_')) for p in sorted(LIB.glob('leonidacollectibles_*.luau')) if '_lang' not in p.stem}
    lists, where = collections.defaultdict(list), {}   # the lists of entries: names by list, and which list an id is in
    for f in ('data', 'extra', 'activities', 'more', 'animals', 'lists', 'finds', 'finds2', 'finds3', 'services', 'added'):
        now = None
        for l in small[f].split('\n'):
            m = re.search(r'\{ ?id = "([^"]+)", name = "', l) or f == 'added' and re.match(r'\s*\["?([\w-]+)"?\] = \{$', l) or f == 'added' and re.match(r'\s*(\w+) = \{', l)
            if m: now = m[1]
            for m in re.finditer(r'\{ ?"([^"]+)", ?(?:-?[\d.]+, ?){0,3}(?:"((?:[^"\\]|\\.)*)")?', l):
                where.setdefault(m[1], now)
                if m[2]: lists[now].append(T.un(m[2]).strip())
    # A row that starts like {"id", "Name"} is a name only; names that are missables, too, are sorted as names.
    for name, some in (('vehicles', 'vehicle standout wyman'), ('weapons', 'weapon variant'), ('animals', 'animal fish fishing deck'),
                       ('activities', 'race trial range drone pool golf challenge videogame gym sit dive'), ('cards', 'card')):
        for k in some.split(): put(name, lists[k])
    named = set(at); put('places', [s for v in lists.values() for s in v])
    call = lambda t: [s for m in re.finditer(r'(?:UI\.notify|wide\.say|PINS\.say)\((.*)$', t, re.M) for s in strings(m[1])]
    told = [s for t in (main, *small.values()) for s in call(t)] + [s for f in ('notice', 'warning', 'first') for s in strings(small[f])]
    put('messages', [s for s in told if re.search('[a-z]{3}', s)])
    i = main.index('local SETTINGS: '); put('settings', strings(main[i:main.index('\n}\n', i)]))
    for f in ('options', 'merge', 'binds', 'listen', 'look', 'buttons'): put('settings', strings(small[f]))
    put('missions', [s for f in ('story', 'tasks', 'mission_text') for s in strings(small[f])])
    put('missables', [s for _, s in T.missables()]); put('missables', strings(small['missed'])); put('missables', [s for s, f in T.MADE.items() if f == 'missed'])
    for f in ('wide', 'menu', 'hover', 'counts', 'jobs', 'session', 'search', 'clothes', 'mapview', 'mapcard', 'box', 'sort', 'vehicles', 'missions', 'speak', 'split', 'fit', 'fishing', 'stats'): put('menu', strings(small[f]))
    put('menu', strings(main))
    put('missions', re.split(r'[|=\n]', small['details'])); details = small['details']
    data = 'data extra activities more animals lists finds finds2 finds3 services added'.split()
    for f in ('lines', 'trophies', 'folds', 'groups', 'kinds', 'pages', 'sets'): put('lists', strings(small[f]))
    for f in data: put('lists', [s for m in re.finditer(r'\b(?:name|one|hint|short|about_it) = ("(?:[^"\\\n]|\\.)*")', small[f]) for s in strings(m[1])])
    put('clues-finds', [T.un(x).strip() for f in ('finds', 'finds2', 'finds3', 'hints', 'lists', 'services') for x in T.notes_of(small[f])])
    put('clues-finds', T.located())
    put('lists', [T.un(x) for f in ('finds', 'finds2', 'finds3', 'services') for x in re.findall(r'\bset = "([^"]+)"', small[f])])
    for f in ('linked', 'neutral', 'sold', 'unique', 'proof', 'needs', 'world', 'stores', *data): put('notes', strings(small[f]))
    made = {s: n for s, n in T.MADE.items()}
    unnumbered = collections.defaultdict(set)   # "Landmark" stands for "Landmark 1" to "Landmark 31"
    for s, n in list(at.items()):
        if re.search(r' \d+$', s): unnumbered[re.sub(r' \d+$', '', s)].add(n)
    everything = '\n'.join([main, *small.values()])
    cards = {}
    for f in ('cards3', 'cards1', 'cards2'):
        for m in re.finditer(r'"((?:[^"\\]|\\.)*)"', small[f]):
            for l in T.un(m[1]).split('\n'):
                if ' ' in l: i, s = l.split(' ', 1); cards.setdefault(s[1:].strip(), where.get(i))
    clues = {'card': 'clues-cards', **dict.fromkeys(('standout', 'variant', 'wyman', 'vehicle', 'weapon', 'garage'), 'clues-vehicles'),
             **dict.fromkeys(('meteorite', 'art', 'jump', 'flamingo', 'doubloon', 'waink', 'mural', 'kitty', 'tag', 'underwater', 'hoop', 'dive', 'style'), 'clues-collectibles')}
    def of(s):   # the file of a text, None: it is nowhere in the mod
        if s in at: return at[s]
        if s in made: return 'menu'
        if s in unnumbered: return next((n for n in NAMES if n in unnumbered[s]), 'places')
        if s in cards: return clues.get(cards[s], 'clues-other')
        if len(s) > 3 and s in details: return 'missions'
        if any(s in t for f, t in small.items() if f.startswith('cards')): return 'clues-other'   # a sentence of a longer clue
        if len(s) > 3 and (s in everything or s.rstrip('.:') in everything): return 'menu'
    # The game's own texts stay out, except words that our menu needs by themselves.
    import game_texts
    ours = {s for s, f in T.in_code().items() if f.removeprefix('leonidacollectibles_') not in ('missables.luau', 'unique.luau')}
    theirs = {s: w for s, w in game_texts.find(T, small, lists, cards, where).items() if s not in ours}
    def sorted_out(s): return theirs.get(s) or ('sets and series' if pieces(s)[1] else None) or (None if re.search('[A-Za-z]', s) else 'only numbers') or next((theirs[f'{s} {n}'] for n in (1, 2) if f'{s} {n}' in theirs), None)
    ours_in = {b for t in theirs for b in pieces(t)[1]}
    def file_of(s):
        if s in ours_in: return 'notes'
        n = of(s); return n if n is None or n in NAMES else 'places'   # a name of our own on a list of names from the game
    return T, file_of, sorted_out
PARTS = re.compile(r'((?:Set|Deck): )([^;]+?)\. (.+)')   # "Set: Hogs. In a safe.": a name from the game and our own sentences
def pieces(s):   # (what stands before, the name), and our sentences
    m = PARTS.fullmatch(s); return (m[1], m[2]) if m else None, re.split(r'(?<=\.) ', m[3]) if m else []

# "Sign 1" to "Sign 35" are one text for translators: "Sign %d". tools/numbered.txt has the texts behind it, and the mod gets a line for each.
# "1 not marked" stays by itself: many languages say it in another way than "%d not marked".
NUMBER = re.compile(r'\d+(?:,\d{3})*')
def one_of(s): return None if '%' in s or s.startswith('1 ') or re.search(r'\d[A-Za-z]|\d:\d', s) or not NUMBER.search(s) else NUMBER.sub('%d', s)
def numbered():   # {"Sign %d": ["Sign 1", ...]}
    out = collections.defaultdict(list)
    for l in NUMBERED.read_text(encoding='utf-8').split('\n') if NUMBERED.exists() else []:
        if l and not l.startswith('#'): out[one_of(l)].append(l)
    return out
def one_translation(some, have):   # of "Sign 1", "Sign 2", ...: the one that fits all of them
    found = collections.Counter()
    for s in some:
        to = have.get(s, ('',))[0]; n = NUMBER.findall(s)
        if to and '%' not in to and NUMBER.findall(to) == n: found[NUMBER.sub('%d', to)] += 1
    return found.most_common(1)[0][0] if found else ''
def with_numbers(to, s):
    n = iter(NUMBER.findall(s)); return re.sub('%d', lambda _: next(n), to)

def sort(texts, of, theirs, before={}):   # {file: English texts}, and those that are gone
    out, gone = {n: [] for n in NAMES}, []; texts = [s for s in dict.fromkeys(texts) if not theirs(s)]; groups = collections.defaultdict(list)
    for s in dict.fromkeys([*texts, *(s for v in numbered().values() for s in v if of(s) and not theirs(s))]):
        if one_of(s): groups[one_of(s)].append(s)
    groups = {k: v for k, v in groups.items() if len(v) > 4 or len(v) > 1 and k.endswith(' %d') or k in before or k in texts}   # not "12 entries": in some languages the words depend on the number
    NUMBERED.write_text('# Made by translations.py: the texts that are one line with %d in translations/.\n' + ''.join(s + '\n' for v in groups.values() for s in v), encoding='utf-8', newline='\n')
    first_of = {k: v[0] for k, v in groups.items()}; own = of
    of = lambda s: own(s) or (own(first_of[s]) if s in first_of else None)
    for s in dict.fromkeys(one_of(s) if one_of(s) in groups else s for s in texts):
        n = of(s)
        if n is None and before.get(s, 'unsure') != 'unsure': gone.append(s)
        else: out[n or 'unsure'].append(s)
    return out, gone
def all_texts(T, first):
    some = [*first, *T.in_code(), *(s for g in T.GROUPS for s in T.of_group(g))]; return some + [b for s in some for b in pieces(s)[1]]
def kept(code): return {g: {l.english: l.to for l in read(KEPT / f'{code}_{g}.txt')[0]} for g in ('menu', 'names') if (KEPT / f'{code}_{g}.txt').exists()}
def keep(code, group, names):   # translations of names from the game, for the mod only
    KEPT.mkdir(exist_ok=True); (KEPT / f'{code}_{group}.txt').write_text('# Names from the game, translated before translations/ had only our own words. Not for translators: they go when the mod reads them from the game.\n' + ''.join(f'{s} = {to}\n' for s, to in names.items()), encoding='utf-8', newline='\n')
def write_english(now):
    for n in NAMES: write(DIR / f'en/{n}.txt', n, 'template', [(s, '', []) for s in now[n]])

def load(code, folder=DIR):   # English: Line, of a whole language
    return {l.english: l for n in NAMES if (folder / code / f'{n}.txt').exists() for l in read(folder / code / f'{n}.txt')[0]}
def fill(code, now, have):   # have: English -> (translation, notes)
    for n in NAMES: write(DIR / code / f'{n}.txt', n, called(code), [(s, *have.get(s, ('', []))) for s in now[n]])
def filled(l):   # notes stay with their line; ours go once it is translated
    ours = (CHANGED, BEFORE, OLD); return l.to, [x for x in l.notes if not (l.to and x.startswith(ours)) and x not in HEADS]
HEADS = {x for n in NAMES for x in head(n, '')}

def start():
    import release; T, of, theirs = sorter(); first = [r[0] for r in T.read(ROOT / 'tools/lang_template.luau') if isinstance(r, tuple)]
    now, _ = sort(all_texts(T, first), of, theirs); write_english(now); known = {s for v in now.values() for s in v}
    for c in T.codes():
        if c in release.KEEP_OUT: continue
        have, two, names = {}, 0, {'menu': {}, 'names': {}}
        for g in ('menu', *T.GROUPS):
            for s, to in T.language(c, g).items():
                if s in have and have[s][0] != to: two += 1
                have.setdefault(s, (to, []))
                bits, there = pieces(s)[1], re.split(r'(?<=\.) ', to)
                if theirs(s) and not bits: names['menu' if g == 'menu' else 'names'].setdefault(s, to)
                if bits and len(there) == len(bits) + 1:
                    for b, x in zip(bits, there[1:]): have.setdefault(b, (x, []))
                    name = there[0].split(': ', 1)[-1].rstrip('.')
                    if name != pieces(s)[0][1]: names['menu'].setdefault(pieces(s)[0][1], name)
        for g, some in names.items():
            if some: keep(c, g, some)
        for k, v in numbered().items():
            if not have.get(k, ('',))[0]: have[k] = (one_translation(v, have), have.get(k, ('', []))[1])
            for s in v: have.pop(s, None)
        lost = [s for s in have if s not in known]; assert all(map(theirs, lost)), (c, [s for s in lost if not theirs(s)][:5])
        fill(c, now, have); print(c, len(have) - len(lost), 'texts taken over,', len(lost), "left out, because they are the game's;", two, 'had a second translation in another group, which the mod did not show')
    table()
def update():
    T, of, theirs = sorter(); before = {s: n for n, v in template().items() for s in v}; assert before, 'no translations/en: run start first'
    now, gone = sort(all_texts(T, before), of, theirs, before); new = [s for v in now.values() for s in v if s not in before]
    followed = {}   # a new text that was another one before
    for s in gone:
        best = difflib.get_close_matches(s, [x for x in new if x not in followed.values()], 1, 0.6)
        if best: followed[s] = best[0]
    write_english(now); known = {s for v in now.values() for s in v}
    for c in codes():
        lines = load(c); moved = {s: l.to for s, l in lines.items() if l.to and s not in known and theirs(s)}   # sorted out since
        if moved: keep(c, 'menu', {**kept(c).get('menu', {}), **moved})
        have = {s: filled(l) for s, l in lines.items()}
        for k, v in numbered().items():
            if not have.get(k, ('',))[0]: have[k] = (one_translation(v, have), have.get(k, ('', []))[1])
            for s in v: have.pop(s, None)
        for s, to in followed.items():
            l = lines.get(s)
            if l is None: continue
            notes = [CHANGED, BEFORE + s, OLD + l.to] if l.to else [x for x in l.notes if x.startswith((CHANGED, BEFORE, OLD))]
            if to not in have or not have[to][0]: have[to] = ('', notes)
        fill(c, now, have)
    table(); print(len(new), 'new texts,', len(followed), 'of them changed ones;', len(gone) - len(followed), 'taken out')
    for s in gone: print('  -', s, *(['->', followed[s]] if s in followed else []))

def check(folder=DIR):
    english = {n: set(v) for n, v in template(folder).items()}; home = {s: n for n, v in english.items() for s in v}; errors = 0
    on_github = os.environ.get('GITHUB_ACTIONS') == 'true'
    def say(kind, path, n, why):
        rel = path.relative_to(folder.parent) if folder.parent in path.parents else path
        print(f'{kind}: {rel}, line {n}: {why}')
        if on_github: print(f'::{kind} file={rel},line={n}::{why.replace("%", "%25")}')
    total = len(home); summary = []
    for c in codes(folder):
        if not CODE.fullmatch(c): say('error', folder / c, 1, 'the name of the folder is not a language code'); errors += 1; continue
        seen, done = {}, collections.Counter()
        for p in sorted((folder / c).rglob('*')):
            if p.is_dir(): continue
            if p.suffix != '.txt' or p.stem not in NAMES or p.parent != folder / c or p.is_symlink(): say('error', p, 1, 'only the files that are in translations/en belong here'); errors += 1; continue
            if p.stat().st_size > 1024 * 1024: say('error', p, 1, 'the file is larger than 1 MB'); errors += 1; continue
            lines, bad = read(p)
            for l in lines:
                if l.english not in home:
                    near = difflib.get_close_matches(l.english, english.get(p.stem, ()), 1, 0.7)
                    bad.append((l.n, 'the English side was changed' + (f'. It has to be: {near[0]}' if near else ', or this text is not in the mod any more')))
                elif l.english in seen: bad.append((l.n, f'this text is there twice, also in {seen[l.english]}'))
                elif wrong(l.english, l.to): bad.append((l.n, wrong(l.english, l.to)))
                else:
                    seen[l.english] = f'{p.stem}.txt, line {l.n}'
                    if l.to: done[p.stem] += 1
                    if l.to and odd(l.english, l.to): say('warning', p, l.n, odd(l.english, l.to))
            for n, why in sorted(bad): say('error', p, n, why)
            errors += len(bad)
        summary.append(f'{c}: {sum(done.values())} of {total} texts')
    print(*summary, sep='\n'); print('no mistakes' if not errors else f'{errors} mistake' + 's' * (errors != 1))
    return errors
def counts():
    rows = []; english = template()
    for c in codes():
        t = {s: l.to for s, l in load(c).items()}; often = [s for n, v in english.items() if FILES[NAMES.index(n)][2] == OFTEN for s in v]; rare = [s for n, v in english.items() if FILES[NAMES.index(n)][2] == RARELY for s in v]
        rows.append((c, *(f'{sum(bool(t.get(s)) for s in v):,} of {len(v):,}' for v in (often, rare))))
    return rows
def table():   # the two tables in translations/README.md
    p = DIR / 'README.md'
    if not p.exists(): return
    text, english = p.read_text(encoding='utf-8'), template()
    files = ['| File | Texts | Contents |', '| :--- | ---: | :--- |']
    for often in (OFTEN, RARELY):
        files.append(f'| **{often[:-1]}** | | |')
        for n, group, o, about in FILES:
            if o != often or not english.get(n): continue
            files.append(f'| `{n}.txt` | {len(english[n]):,} | {about} |')
    langs = ['| Language | Folder | Files that change with most updates | Files that rarely change |', '| :--- | :--- | ---: | ---: |'] + [f'| {own_names().get(c, "")} | `{c}` | {a} | {b} |' for c, a, b in counts()]
    for name, rows in (('files', files), ('languages', langs)): text = re.sub(rf'(<!-- {name} -->\n).*?(<!-- end -->)', lambda m: m[1] + '\n'.join(rows) + '\n' + m[2], text, flags=re.S)
    p.write_text(text, encoding='utf-8', newline='\n')

def luau(code, out, as_code=None):   # the language files of the mod, made from checked lines only
    lines, home = load(code), {s: n for n, v in template().items() for s in v}; made = []
    old = kept(code); names = {s: to for v in old.values() for s, to in v.items()}; mine = {s: l.to for s, l in lines.items() if l.to and s in home and not wrong(s, l.to)}; joined = {}
    import texts as T
    for f in sorted(LIB.glob('leonidacollectibles_*.luau')):   # "Set: Hogs. In a safe." has our words in it, so it is put together here
        if '_lang' in f.stem: continue
        for s in map(T.un, re.findall(r'"((?:Set|Deck): (?:[^"\\]|\\.)*)"', f.read_text(encoding='utf-8'))):
            head, bits = pieces(s)
            if bits and head[0].strip() in mine and all(b in mine for b in bits): joined[s] = f'{mine[head[0].strip()]} {names.get(head[1], head[1])}. ' + ' '.join(mine[b] for b in bits)
    some = numbered()
    for group in ('menu', 'names', 'about'):
        rows = [f'{x} = {l.to if x == s else with_numbers(l.to, x)}' for s, l in lines.items() if l.to and s in home and GROUP[home[s]] == group and not wrong(s, l.to) for x in [s, *some.get(s, [])]]
        rows += [f'{s} = {to}' for s, to in {**old.get(group, {}), **(joined if group == 'menu' else {})}.items() if not wrong(s, to) and s not in mine]
        if not rows and group != 'menu': continue
        top = f'# Made by tools/translations.py from translations/{code}. Change it there.\n' + (f'# {CREDIT[group]}\n' if group in CREDIT else ''); parts, size = [[]], 0
        for r in rows:
            size += len(r.encode()) + 1
            if size > MOST - 1024: parts.append([]); size = len(r.encode()) + 1
            parts[-1].append(r)
        for i, part in enumerate(parts, 1):
            text = top + '\n'.join(part) + '\n'; assert ']==]' not in text
            name = f'leonidacollectibles_lang_{as_code or code}{"" if group == "menu" else "_" + group}{"" if i == 1 else f"_{i}"}.luau'
            (out / name).write_text('return [==[\n' + text + ']==]\n', encoding='utf-8', newline='\n'); made.append(name)
    return made
def build():
    if check(): sys.exit('nothing was written')
    import release
    for p in LIB.glob('leonidacollectibles_lang_*.luau'): p.unlink()
    rows = own_names()
    for c in codes():
        if c in release.KEEP_OUT: print(f'{c}: left out, see tools/not_released.txt'); continue
        if c not in rows: print(f'{c}: left out, it has no row in leonidacollectibles_langs.luau'); continue
        print(c, *luau(c, LIB))
def take(code, files):
    if not (DIR / code).exists(): sys.exit(f'there is no translations/{code}: run new {code} first')
    home = {s: n for n, v in template().items() for s in v}; have = {s: filled(l) for s, l in load(code).items()}; new = other = 0
    for f in map(Path, files):
        lines, bad = read(f); bad = [b for b in bad if f.read_bytes().decode('utf-8-sig').split('\n')[b[0] - 1].strip() not in ('return [==[', ']==]')]
        for l in lines:
            if not l.to or l.to == have.get(l.english, ('',))[0]: continue
            why = wrong(l.english, l.to) if l.english in home else 'not a text of the mod' + ''.join(f'. Close to: {x}' for x in difflib.get_close_matches(l.english, home, 1, 0.8))
            if why: bad.append((l.n, why)); continue
            if have.get(l.english, ('',))[0]: other += 1; print(f'{f.name}, line {l.n}, replaced: {l.english} = {have[l.english][0]}  ->  {l.to}')
            else: new += 1
            have[l.english] = (l.to, [])
        for n, why in sorted(bad): print(f'{f.name}, line {n}, not taken: {why}')
    fill(code, template(), have); table(); print(f'{new} new translations, {other} replaced')

if __name__ == '__main__':
    do, *more = sys.argv[1:] or ['']
    if more and do in ('test', 'take', 'new') and not CODE.fullmatch(more[0]): sys.exit(f'not a language code: {more[0]}')
    if do == 'start': start()
    elif do == 'update': update()
    elif do == 'check': sys.exit(1 if check(Path(more[0]).resolve() if more else DIR) else 0)
    elif do == 'build': build()
    elif do == 'test' and more:
        out = Path(more[1]) if len(more) > 1 else ROOT / 'dist/translation-test'; out.mkdir(parents=True, exist_ok=True); print(*luau(more[0], out, 'test'))
    elif do == 'take' and len(more) > 1: take(more[0], more[1:])
    elif do == 'new' and more: assert not (DIR / more[0]).exists(), 'it is there already'; fill(more[0], template(), {}); table()
    else: sys.exit(__doc__)
