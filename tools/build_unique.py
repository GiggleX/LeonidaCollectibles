"""Makes leonidacollectibles_unique.luau: the parts of standout cars and weapon variants that no shop sells. From unique_cars.tsv and
unique_weapons.tsv, which were read from the game's files. A part nobody could name is left out; what is not in the lists is not proven either way.
better_parts.tsv and better_weapon_parts.tsv: parts that change the ratings, against the best a shop sells for the same slot. usage: build_unique.py
A line: the id, the parts that only change the looks, and for each part with an effect "|part;effect;than;the shop's effect;better;worse;warning":
effect: number of the rating (1 to 5 as on the page of a car, a to d of a gun) and its value, "~" before an estimate. than: a - sold for no car at all, n - not for this one,
e - not for this one, but some normal ones have it, s - the shop's effect follows, 0 - no gun store has a part for the slot. A part with the same effect as one from a store is left out.
warning: ! - best kept, !! - the same, but it is not sure yet that no shop sells it for this car, ? - a matter of taste, nothing - no warning. A gun's parts start with "~". Guns have none: unique ones can't be modified (the author, in the game, 2026-12-29)."""
import csv, re
from pathlib import Path
here = Path(__file__).resolve().parent; lib = here.parent / 'scripts/lib'
known = ''.join((lib / f'leonidacollectibles_{f}.luau').read_text(encoding='utf-8') for f in ('added', 'lists', 'groups'))
read = lambda f: list(csv.DictReader(open(here / f, encoding='utf-8'), delimiter='\t'))
def rows():
    out, better = {}, {(r['id'], r['part']) for r in read('better_weapon_parts.tsv')}
    for f in ('cars', 'weapons'):
        for r in read(f'unique_{f}.tsv'):
            if r.get('label_source') == 'unknown' or not r['label'] or (r['id'], r['part']) in better: continue
            assert r['id'] in known, r['id']; assert not set(r['label']) & set(',;|"'), r['label']
            if r['label'] not in out.setdefault(r['id'], []): out[r['id']].append(r['label'])
    return out
CAR = {'speed': '1', 'acceleration': '2', 'asphalt': '3', 'off-road': '4', 'strength': '5'}; GUN = {'damage': 'a', 'accuracy': 'b', 'handling': 'c', 'range': 'd'}
UNSURE = {'s-sals-chino'}   # "open" in the table: the author still has to look whether Euroform sells the part for a normal one (2026-12-29). Shown, but without saying that no shop sells it
def best():   # id -> the lines of its better parts
    out = {}; up = lambda s: s[0].upper() + s[1:]
    def add(i, part, *more): line = (up(part), *more); assert i in known and not any(set(x) & set(';|"\\') for x in line), line; out.setdefault(i, []).append(line)
    for r in read('better_parts.tsv'):
        how, state = r['effect_status'].split(',')[0], r['status']
        if state == 'open' and r['id'] in UNSURE: state = 'unsure'
        if state == 'open': continue   # not decided yet
        assert state in ('ready', 'unsure', 'not exclusive', 'trade-off') and how in ('exact', 'calculated', 'estimate'), r
        def nums(s): got = re.findall(r'([a-z-]+) (?:about )?([+-][\d.]+)', s); assert got and len(got) == s.count(',') + 1, s; return {CAR[k]: v for k, v in got}
        a, b = nums(r['effect']), nums(r['best_shop_effect']) if r['best_shop_part'] != 'none' else {}; assert (how == 'estimate') == ('about' in r['effect']), r
        say = lambda d: ' '.join(k + ('~' if how == 'estimate' else '') + v for k, v in sorted(d.items()))
        win, lose = ([k for k in CAR.values() if b and (float(a.get(k, 0)) - float(b.get(k, 0))) * s > 0.001] for s in (1, -1)); assert bool(lose) == (state == 'trade-off'), r
        than = 'e' if state == 'not exclusive' else 's' if b else 'a' if r['sold_for_any_car'] == 'no' and r['slot'] in ('tires armor', 'window armor', 'body armor') else 'n'
        add(r['id'], r['part_name'], say(a), than, say(b), ''.join(win), ''.join(lose), {'ready': '!', 'unsure': '!!', 'trade-off': '?', 'not exclusive': ''}[state])
    for r in read('better_weapon_parts.tsv'):
        name = r['slot'] if 'probably' in r['part_name'] else {'red dot': 'red dot sight', 'small red dot': 'small red dot sight'}.get(r['part_name'], r['part_name']); v = r['verdict']; sold = r['best_store_part'] != 'none'
        assert v in ('better', 'none sold', 'trade-off', 'equal') and sold == (v != 'none sold') and r['warning'].startswith('no' if v == 'equal' else 'yes'), r
        say = lambda d: ' '.join(GUN[k] + d[k] for k in GUN if d[k] not in ('0', '')); a = {k: r[k] for k in GUN}; b = {k: r.get('store_' + k, '0') for k in GUN}
        win, lose = ([GUN[k] for k in GUN if (float(a[k]) - (float(b[k]) if sold else 0)) * s > 0.001] for s in (1, -1))
        if v == 'equal': assert not win + lose, r; continue   # so it isn't unique
        assert (win, lose) == tuple([GUN[k] for k in GUN if k in r[c].split(', ')] for c in ('wins', 'loses')), (r, win, lose)
        if v == 'none sold': win = lose = []   # the effect says it
        add(r['id'], name, say(a), 's' if sold else '0', say(b) if sold else '', ''.join(win), ''.join(lose), '')
    return out
def labels(): return sorted({l for v in rows().values() for l in v} | {p[0] for v in best().values() for p in v})
if __name__ == '__main__':
    out, more = rows(), best(); guns = {r['id'] for f in ('unique_weapons.tsv', 'better_weapon_parts.tsv') for r in read(f)}
    (lib / 'leonidacollectibles_unique.luau').write_text('-- Made by tools/build_unique.py from the game\'s files: parts of standout cars and weapon variants that no shop sells. The tool says how to read a line.\n'
        '-- What is not here is not proven, so the mod says nothing about it.\nreturn { text = "\\n' + '\\n'.join(f'{i} {"~" if i in guns else ""}{",".join(out.get(i, []))}{"".join("|" + ";".join(p) for p in more.get(i, []))}' for i in dict.fromkeys([*out, *more])) + '\\n" }\n', encoding='utf-8', newline='\n')
    print(len(out), 'with parts that only change the looks,', sum(map(len, more.values())), 'parts with an effect on', len(more))
