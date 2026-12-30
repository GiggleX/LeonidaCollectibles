"""Writes scripts/lib/leonidacollectibles_ratings.luau: what the game's cards say of each weapon, weapon variant and standout vehicle.
usage: build_ratings.py [folder with build_weapons.tsv and build_cars.tsv] [tbd|about|read]. The tables are only read: id, name, rating, value, scale, shown_in_game, status.
A value marked as exact always goes in. The others: tbd - none of them, the menu says "TBD" (this is how it starts). about - the calculated ones with "~" before them.
read - those that someone has read off the card in the game (their status starts with "read"), "TBD" for the rest. The two overall ratings of a car only go in together, and only when both are exact. The gun a variant is made of is from unique_weapons.tsv."""
import csv, re, sys
from collections import defaultdict
from pathlib import Path
here = Path(__file__).resolve().parent; lib = here.parent / 'scripts/lib'
args = [a for a in sys.argv[1:] if a not in ('tbd', 'about', 'read')]; UNPROVEN = next((a for a in sys.argv[1:] if a not in args), 'tbd')
data = Path(args[0]) if args else here.parent.parent / 'stats-research/unique'
GUN = ('damage', 'accuracy', 'handling', 'range'); CAR = ('speed', 'acceleration', 'asphalt', 'offroad', 'strength'); ALL = ('overall_offroad', 'overall_asphalt')   # these two from 0 to 1000
# the planes, helicopters, boats and bicycles among the standouts: the game shows no ratings for them (seen in the game)
NONE = set('''k-10ae2625 k-19d2340d k-21de78c4 k-3cb4ba66 k-3f2a0cf3 k-46f03f68 k-50883601 k-5146cde3 k-568917c0 k-6a8f503d k-712b218c k-7b889598 k-7e7c4236 k-7f3252b7 k-99b081e k-9cfd1970
    k-a1fa81f9 k-aa87c1c9 k-af71f266 k-b1315f87 k-b637068f k-b7ef1a57 k-b852dc90 k-c7f161b9 k-c9ff270b k-ca7bc3d0 k-d8fb92df k-e1a4f886 k-e4a8586c k-ec6dd54a k-ff57b260
    s-midsummer-erode k-cd3a5d4b s-typhoon-squalo
    k-45e00fa k-eb73d48f k-770c2153 k-5ba71c65 k-45cac0f8 k-63a09d9a'''.split())
# Seen on the parts of these three (stats-research/unique/weapon_calc.tsv); they have no part of their own, so unique_weapons.tsv leaves them out
ALSO = {'k-da248785': 'g-pistol_service_default', 'k-a0bb0fa6': 'g-shotgun_pumpaction_default', 'k-5f754aa1': 'g-autorifle_carbine_default'}
def keys(cat):   # id -> its hashes
    part = (lib / 'leonidacollectibles_lists.luau').read_text(encoding='utf-8').split(f'id = "{cat}"')[1].split('\n{ id = ')[0]
    if cat == 'standout': part += '\n' + '\n'.join(l for l in (lib / 'leonidacollectibles_added.luau').read_text(encoding='utf-8').split('\n') if l.startswith('{ "s-'))
    gone = set(re.findall(r'(?m)^drop\t(\S+)', (here / 'added_names.tsv').read_text(encoding='utf-8'))) if cat == 'standout' else ()   # the game does not count these, so the mod leaves them out
    return {m[1]: {int(k, 16) for k in re.findall('0x[0-9a-f]+', m[2])} for m in re.finditer(r'^\{ "([^"]+)",([^\n]*)', part, re.M) if m[1] not in gone}
# Not in the table, and nobody has looked at its card yet: "TBD" for all
OPEN = set('s-holdout-sungrazer'.split())
# Nobody saw a card of these three; the author wants the numbers of the game's own list of items shown all the same (2026-12-29)
FILES = {'g-launched_speargun_default', 'g-special_flaregun_default', 'g-special_stungun_default'}
def table(name, which):
    out, held, seen = defaultdict(dict), 0, set()
    for r in csv.DictReader(open(data / name, encoding='utf-8'), delimiter='\t'):
        whole = which is CAR and r['rating'] in ALL; assert (r['rating'] in which or whole) and r['shown_in_game'] == 'yes' and (r['id'], r['rating']) not in seen, r; seen.add((r['id'], r['rating'])); v = out[r['id']]
        s = 'exact' if r['id'] in FILES else r['status']; assert re.match(r'(exact|calculated|measured|read)\b', s) and r['scale'] == ('0-1000' if whole else '0-10') and 0 <= float(r['value']) <= (1000 if whole else 10), r; n = round(float(r['value']) * (1 if whole else 10))
        if whole:
            if s.startswith('exact'): v[r['rating']] = n
            continue
        if s.startswith('exact') or s.startswith('read') and UNPROVEN == 'read': v[r['rating']] = n
        else: held += 1; v[r['rating']] = n + 128 if UNPROVEN == 'about' and re.match(r'(calculated|measured)\b', s) else None
    return out, held
def main():
    guns, variants, cars = keys('weapon'), keys('variant'), keys('standout'); w, held_w = table('build_weapons.tsv', GUN); c, held_c = table('build_cars.tsv', CAR)
    assert not set(w) - set(guns) - set(variants), set(w) - set(guns) - set(variants); assert not set(c) - set(cars), set(c) - set(cars)
    left = set(cars) - set(c); assert NONE <= left and left - NONE <= OPEN, ('without a rating:', left - NONE - OPEN, NONE - left)
    base = dict(ALSO)
    for r in csv.DictReader(open(here / 'unique_weapons.tsv', encoding='utf-8'), delimiter='\t'):
        if r['id'] not in w: continue
        g = [k for k, v in guns.items() if int(r['base_gun_hash'], 16) in v]; assert len(g) == 1 and base.setdefault(r['id'], g[0]) == g[0], r
    row = lambda v, which: ''.join('--' if v.get(k) is None else f'{v[k]:02x}' for k in which)
    first = [k for k in guns if k in w]; lines = [f'{k} {row(w[k], GUN)}' for k in first]; alone = []
    for k in variants:
        if k in w:
            g = base.get(k); known = g in first; lines.append(f'{k} {row(w[k], GUN)}' + (f'{first.index(g) + 1:02x}' if known else ''))
            if not known: alone.append(k)
    lines += [f'{k} {row(c[k], CAR)}' + ('%03x%03x' % tuple(c[k][a] for a in ALL) if all(a in c[k] for a in ALL) else '') for k in cars if k not in NONE]; no = [k for k in c if not all(a in c[k] for a in ALL)]
    (lib / 'leonidacollectibles_ratings.luau').write_text(HEAD + '\n'.join([''] + lines) + '\n' + TAIL, encoding='utf-8', newline='\n')
    print(len(first), 'guns,', len(set(w) - set(first)), 'variants,', len(c), 'standouts,', len(left - NONE), 'more open; held back:', held_w, 'and', held_c, 'values not exact, shown as', UNPROVEN, '; variants without a gun to compare with:', alone, '; without overall ratings:', no)
HEAD = '''--!nonstrict
-- What the game's cards say of weapons, weapon variants and standout vehicles. Made by tools/build_ratings.py.
-- A line for each: two digits for a rating from 0 to 10 (times ten), "--" while a value is not certain, 128 more if it is only calculated ("~" on the page).
-- Behind a standout's five: its overall ratings off-road and on asphalt, from 0 to 1000, three digits each. Behind a variant's four: which of the guns above it is made of. All in one text: as tables it took ten times the memory.
local ratings = {}
local ROWS = [[
'''
TAIL = ''']]

local function row(id)
    local _, e = string.find(ROWS, "\\n" .. id .. " ", 1, true)
    return e ~= nil and string.match(string.sub(ROWS, e + 1, e + 17), "^%S+") or nil
end
local function numbers(line, many)
    local out = {}
    for n = 1, many do
        out[n] = tonumber(string.sub(line, n * 2 - 1, n * 2), 16) or false
    end
    return out
end
-- Its numbers, in the order of the page; false: not certain yet, 128 more: only calculated. For a variant also the numbers of the gun it is made of, and that gun's id.
function ratings.car(id)
    local line = row(id)
    local out = line ~= nil and numbers(line, 5) or nil
    if out ~= nil and #line == 16 then
        out[6], out[7] = tonumber(string.sub(line, 11, 13), 16), tonumber(string.sub(line, 14, 16), 16)
    end
    return out
end
function ratings.gun(id)
    local line = row(id)
    if line == nil then
        return nil
    end
    local out = numbers(line, 4)
    local n = tonumber(string.sub(line, 9), 16) or 0
    if n > 0 then
        for base in string.gmatch(ROWS, "%S+ %S+") do -- the guns stand first
            n = n - 1
            if n == 0 then
                local gun = string.match(base, "^%S+")
                return out, numbers(row(gun), 4), gun
            end
        end
    end
    return out
end
return ratings
'''
if __name__ == '__main__': main()
