"""Writes scripts/lib/leonidacollectibles_proof.luau: lists whose entries have a mark each, and are only ticked while the marks agree with
the game's own total. Races, challenges: tools/races.tsv, tools/challenges.tsv. usage: build_proof.py
Ids: GTA-VI-Save-Library and Save Garage, both GPL-3.0; every code was recomputed from its name."""
import collections, re
from pathlib import Path
here = Path(__file__).resolve().parent; lib = here.parent / 'scripts/lib'
rows = lambda n: [l.split('\t') for l in (here / n).read_text(encoding='utf-8').splitlines() if l and l[0] != '#']
TOTAL = 0x5b5eeffe
race_id = lambda r: f'race-{int(r[6], 16):08x}'
chal_id = lambda r: f'challenge-{int(r[3], 16):08x}'
GAMES = [('Street Trash III Dezombifier', 0xc8a2cac4), ('Tenebrae Lux', 0x8186e29e), ('Bang for Your Buck', 0x898af4d3), ('Time Jackers Rewind', 0x7143df04)]
game_id = lambda c: f'videogame-{c:08x}'
POOL = {'pool--6372-3572': 0xb7b737ec, 'pool--4148-1014': 0xd1fa6148, 'pool--2255--5280': 0x0e97d8b9, 'pool--2587--3894': 0xc2f6715e,
    'pool--2021-3912': 0xebaf2acb, 'pool--2835-834': 0x2219eac0, 'pool--1106-6495': 0x02ee1e5a}
GOLF = {'golf--279-3736': 0x0dfcae47, 'golf--3881-706': 0xd4ccf765}
BOTTLES = [0x04845f87, 0xa506a081, 0xb6c94406, 0x61e99a44, 0x74533f17, 0x8370dd52]
def main():
    groups = collections.OrderedDict()   # list: [name, total (base, qualifier, owner), how, [(id, code)]]
    by = collections.OrderedDict()
    for r in rows('races.tsv'): by.setdefault((r[0], int(r[1], 16)), []).append((race_id(r), int(r[6], 16)))
    groups['race'] = [(n, (0xd70bb3fc, c, TOTAL), 'base = 0x2984a514', v) for (n, c), v in by.items()]
    by = collections.OrderedDict()
    for r in rows('challenges.tsv'): by.setdefault((r[0], int(r[2], 16)), []).append((chal_id(r), int(r[3], 16)))
    groups['challenge'] = [(n, (0xa1a4b648, c, TOTAL), f'set = 0x{c:08x}', v) for (n, c), v in by.items()]
    groups['videogame'] = [('all', (0x40af8eca, 0, 0xe92206e3), 'base = 0xd7a1767d, owner = true', [(game_id(c), c) for _, c in GAMES])]
    groups['golf'] = [('all', (0xef2d00a2, 0, TOTAL), 'base = 0x1a10279d, owner = true', list(GOLF.items()))]
    groups['pool'] = [('all', (0xe63546fd, 0xda956bab, TOTAL), 'base = 0x68ea5b9f', list(POOL.items()))]
    groups['bottle'] = [('all', (0x61f97681, 0, TOTAL), 'base = 0x66593d26', [(f'bottle-{i}', c) for i, c in enumerate(BOTTLES, 1)])]
    assert sum(len(g[3]) for g in groups['race']) == 40 and [len(g[3]) for g in groups['challenge']] == [10] * 8
    have = set(re.findall(r'(?m)^\{ "([^"]+)"', (lib / 'leonidacollectibles_data.luau').read_text(encoding='utf-8') + (lib / 'leonidacollectibles_activities.luau').read_text(encoding='utf-8')))
    lost = [i for v in groups.values() for g in v for i, _ in g[3] if i not in have]; assert not lost, lost
    out = ['--!nonstrict', '-- Lists with a mark for each entry that nobody has seen in a running game yet. Made by tools/build_proof.py.',
        '-- A group is only ticked while its marks say as many as the game\'s own total; else the total is all there is. In plain Lua, for tests/test_proof.py.',
        '-- total: { base, qualifier, owner }. base: the statistic of an entry, its code is the qualifier, or the owner (owner = true). set: a set of challenges.',
        'local proof = { groups = {']
    for k, v in groups.items():
        out.append(f'    {k} = {{')
        for n, t, how, ids in v:
            out.append(f'        {{ name = "{n}", total = {{ 0x{t[0]:08x}, {hex(t[1])}, 0x{t[2]:08x} }}, {how},')
            out.append('            ids = { ' + ', '.join(f'"{i}"' for i, _ in ids) + ' },\n            codes = { ' + ', '.join(f'0x{c:08x}' for _, c in ids) + ' } },')
        out.append('    },')
    out.append('} }\n' + '''
-- cat: the list. value(mark): a statistic. goal(set, code): is this challenge done? nil: the game can't be asked. found: gets the ids. log(text).
-- Gives back the game's total of all groups.
function proof.sync(cat, value, goal, found, log)
    local sum = 0
    for _, g in ipairs(proof.groups[cat.id]) do
        local all, n, on = value(g.total), 0, {}
        if g.set == nil or all > 0 then -- no challenge done: nothing to ask for
            for i, id in ipairs(g.ids) do
                local got = false
                if g.set ~= nil then
                    got = goal(g.set, g.codes[i]) == true
                elseif g.owner then
                    got = value({ g.base, 0, g.codes[i] }) >= 1
                else
                    got = value({ g.base, g.codes[i], 0x5b5eeffe }) >= 1
                end
                if got then
                    n = n + 1
                    on[n] = id
                end
            end
        end
        g.ok = n == all
        if g.ok then
            for _, id in ipairs(on) do
                found[id] = true
            end
        end
        if g.n ~= n or g.all ~= all then
            g.n, g.all = n, all
            log(string.format("check: %s: %s: %d by entry, the game's total %d%s", cat.id, g.name, n, all, g.ok and "" or ": they don't agree, so nothing is ticked"))
            if n > 0 then
                log(string.format("check: %s: %s: %s", cat.id, g.name, table.concat(on, " ")))
            end
        end
        sum = sum + all
    end
    return sum
end

-- Another save was loaded.
function proof.reset()
    for _, groups in pairs(proof.groups) do
        for _, g in ipairs(groups) do
            g.ok, g.n, g.all = nil, nil, nil
        end
    end
end

-- Does the game tick this entry? Only once its group was read and agrees.
function proof.ticks(s)
    for _, g in ipairs(proof.groups[s.cat.id] or {}) do
        for _, id in ipairs(g.ids) do
            if id == s.id then
                return g.ok == true
            end
        end
    end
    return false
end

-- The names of the groups that don't agree, or nil.
function proof.odd(id)
    local out = {}
    for _, g in ipairs(proof.groups[id] or {}) do
        if g.ok == false then
            table.insert(out, g.name)
        end
    end
    return #out > 0 and out or nil
end

return proof''')
    (lib / 'leonidacollectibles_proof.luau').write_text('\n'.join(out) + '\n', encoding='utf-8', newline='\n')
    print({k: sum(len(g[3]) for g in v) for k, v in groups.items()}, 'entries')
if __name__ == '__main__': main()
