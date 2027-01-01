"""Which texts are the game's, not ours: names of missions, vehicles, animals, clothes and so on. They don't go into translations/, because nobody
should translate them by hand and they aren't ours to hand out. Used by translations.py. By where a text stands in the mod, not by how it looks.
tools/not_ours.txt has the ones that no rule finds."""
import collections, re
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
# list of entries: what its names are. Lists that are not here have names of our own (Landmark 1, UFO: South Gellhorn Car, North Balsero Lockup).
KINDS = {'vehicles': 'vehicle standout wyman', 'weapons': 'weapon variant', 'animals and fish': 'animal fish fishing deck', 'trading cards': 'card',
         'stores, banks and pawn shops': 'stickup drivethru smash bank vault payday', 'properties': 'garage', 'watches and books': 'watch book',
         'races and race challenges': 'race trial', 'challenges': 'challenge', 'video games': 'videogame', 'murals and playlists': 'mural playlist',
         'places of activities': 'range drone pool golf gym dive', 'labs, gang places and meditation spots': 'gang sit',
         'map regions, hunting areas and golf courses': 'region hunting golfcourse', 'cheats': 'cheat', 'clothing': 'unique', 'shops and services': 'salon food store fuel money leisure'}
KIND = {k: n for n, v in KINDS.items() for k in v.split()}
SMALL = {'of', 'the', 'and', 'a', 'in', 'on', 'at', 'for', 'de', 'del', 'la', 'to', 'y'}
def only_names(s):   # nothing but capitals: a name, or several
    words = re.findall(r"[^\s,/&-]+", s); return bool(words) and all(w[0].isupper() or w[0].isdigit() or w.lower() in SMALL for w in words)

def find(T, small, lists, cards, where):
    """T: tools/texts.py. small: the scripts without comments, by name. lists: names by list. cards: clue -> list. -> {text: what it is}"""
    out = {}; strings = lambda t: [s.strip() for m in re.finditer(r'"((?:[^"\\\n]|\\.)*)"', t) for s in T.un(m[1]).split('\n')]
    def put(what, some):
        for s in some: out.setdefault(s.strip(), what)
    put('missions and tasks', [T.un(m[1]) for f in ('story', 'tasks') for m in re.finditer(r'(?m)^\s*\{ \d, "((?:[^"\\]|\\.)*)"', small[f])])
    put('missions and tasks', [s for s in re.findall(r'(?m)^([^|\n]+)\|\w+=', small['details'])])
    for name, value in re.findall(r'\|(\w+)=([^|\n]*)', small['details']):
        if name == 'by': put('people', [x for x in (value, *re.split(r'[;,] ', value)) if only_names(x) and not re.search(r' and |, ', x)])
        if name == 'after': put('missions and tasks', value.split('; '))
        if name == 'place' and only_names(value): put('places in missions', [value])
    for k, v in lists.items():
        if k in KIND: put(KIND[k], v)
    put('clothing', T.of_group('clothes'))
    put('stores, banks and pawn shops', [T.un(m[1]) for m in re.finditer(r'(?m)^\s*\{ "((?:[^"\\]|\\.)*)", "\w+", -?\d', small['stores'])])
    i = small['linked']; put('watches and books', [s for s in strings(i) if re.match(r"(B&G|Crowex|Novak|Kronos|Gaulle)\b.*", s)])
    for f in ('activities', 'lists', 'extra'): put('sets and series', [T.un(m[1]) for m in re.finditer(r'\bset = "((?:[^"\\]|\\.)*)"', small[f])])
    put('sets and series', re.findall(r'\{ name = "([^"]+)", total', small['proof']))
    notes = [s for f in ('data', 'extra', 'activities', 'more', 'animals', 'lists', 'finds', 'finds2', 'finds3', 'services', 'added') for s in strings(small[f])]
    put('sets and series', [s for s in notes if re.match(r'(Set|Deck): ', s)])
    put('descriptions of gang places, banks and shops', [s for s in [*notes, *cards, *(t for f in small.values() for t in strings(f))] if len(s) > 30 and re.search(r'Take value: |Key valuables: ', s)])
    put('challenges of the stunt jumps', [s for s in notes if s.startswith('Challenge: ')])
    put('tattoos', [s for v in lists.values() for s in v if re.match(r'Tattoo, .+ & ', s)])
    m = small['lists']; put('items', [T.un(x) for x in re.findall(r'\{ "r-[^\n]*note = "((?:[^"\\]|\\.)*)"', m)])
    for s, kind in cards.items():
        if not re.search('[a-z]{2}', s) or not re.search(r'[A-Za-z]{3}', re.sub(r'\$[\d,]+|-', '', s)): put('only numbers', [s])
        if kind in ('standout', 'dive'): put('descriptions of standout vehicles and treasures', [s, *(b for b in re.split(r'; |(?<=\.) ', s) if len(b) > 12)])
        if s.startswith('Challenge: '): put('challenges of the stunt jumps', [s])
        if kind in ('gang', 'bank', 'smash', 'stickup', 'payday', 'vault', 'drivethru'): put('descriptions of gang places, banks and shops', [s, *s.split('; '), *re.split(r'; |(?<=\.) ', s)])
    for s in ('The coins are in the Nature & Sea category.', 'Unnamed utility vehicle', 'In a safe.', 'Route 1', 'Route 2', 'Unnamed Race', 'ATM', 'Electric Vehicle Charger', 'Car rental'): out.pop(s, None)   # our own words among them
    put('places', [s for f in small.values() for s in strings(f) if re.fullmatch(r'Location: [^.]+', s)] + [s for s in cards if re.fullmatch(r'Location: [^.]+', s)])
    for l in (ROOT / 'tools/not_ours.txt').read_text(encoding='utf-8').split('\n'):
        if l.startswith('## '): what = l[3:].strip()
        elif l.strip() and not l.startswith('#'): put(what, [l])
    return out
